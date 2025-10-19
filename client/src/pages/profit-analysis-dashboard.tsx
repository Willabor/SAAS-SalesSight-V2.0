import { useState } from "react";
import { useQuery, useMutation, useQueryClient } from "@tanstack/react-query";
// Profit Analysis Dashboard with Trends, Vendor, and Color Analytics
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from "@/components/ui/table";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { Progress } from "@/components/ui/progress";
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs";
import { RefreshCw, TrendingUp, AlertTriangle, DollarSign, Package } from "lucide-react";
import { formatCurrency, formatNumber } from "@/lib/formatters";
import { AppHeader } from "@/components/app-header";

interface ProfitOpportunity {
  sku: string;
  styleNumber: string;
  vendorName: string;
  color: string;
  size: string;
  inseam: string;
  profitOpportunity: string; // Numeric from DB comes as string
  urgencyLevel: "CRITICAL" | "LOW" | "MONITOR" | "GOOD" | "HEALTHY";
  daysUntilStockout: number;
  currentInventory: number;
  velocity30d: string; // Numeric from DB comes as string
  recommendedAction: string;
  predictedNetProfit: string | null; // Numeric from DB comes as string
  profitabilityTier: string | null;
}

interface SummaryStats {
  total_opportunity: number;
  critical_opportunity: number;
  sku_count: number;
  avg_roi: number;
  last_updated: string;
}

interface RecalculateStatus {
  status: "idle" | "processing" | "completed" | "error";
  progress: number;
  skus_processed: number;
  total_skus: number;
  opportunities_found?: number;
  total_opportunity?: number;
  error_message?: string;
}

interface TrendData {
  analysis_date: string;
  total_opportunity: number;
  avg_roi: number;
  sku_count: number;
  critical_count: number;
}

interface VendorData {
  vendor_name: string;
  total_opportunity: number;
  avg_roi: number;
  sku_count: number;
  critical_skus: number;
  avg_margin: number;
}

interface ColorData {
  color: string;
  total_opportunity: number;
  avg_roi: number;
  sku_count: number;
  critical_skus: number;
  avg_velocity: number;
}

export default function ProfitAnalysisDashboard() {
  const queryClient = useQueryClient();
  const [showRecalcModal, setShowRecalcModal] = useState(false);
  const [recalcStatus, setRecalcStatus] = useState<RecalculateStatus>({
    status: "idle",
    progress: 0,
    skus_processed: 0,
    total_skus: 0,
  });

  // Filters
  const [vendorFilter, setVendorFilter] = useState<string>("all");
  const [colorFilter, setColorFilter] = useState<string>("all");
  const [urgencyFilter, setUrgencyFilter] = useState<string>("all");

  // Fetch summary stats
  const { data: summary } = useQuery<SummaryStats>({
    queryKey: ["profit-analysis-summary"],
    queryFn: async () => {
      const res = await fetch("/api/profit-analysis/summary");
      if (!res.ok) throw new Error("Failed to fetch summary");
      return res.json();
    },
    refetchInterval: 5 * 60 * 1000, // Refetch every 5 minutes
  });

  // Fetch profit opportunities
  const { data: opportunities = [], isLoading } = useQuery<ProfitOpportunity[]>({
    queryKey: ["profit-opportunities", vendorFilter, colorFilter, urgencyFilter],
    queryFn: async () => {
      const params = new URLSearchParams();
      if (vendorFilter !== "all") params.append("vendor", vendorFilter);
      if (colorFilter !== "all") params.append("color", colorFilter);
      if (urgencyFilter !== "all") params.append("urgency", urgencyFilter);
      params.append("limit", "50");

      const res = await fetch(`/api/profit-analysis/opportunities?${params}`);
      if (!res.ok) throw new Error("Failed to fetch opportunities");
      return res.json();
    },
  });

  // Fetch trends data
  const { data: trendsData = [], isLoading: trendsLoading } = useQuery<TrendData[]>({
    queryKey: ["profit-analysis-trends"],
    queryFn: async () => {
      const res = await fetch("/api/profit-analysis/trends");
      if (!res.ok) throw new Error("Failed to fetch trends");
      return res.json();
    },
  });

  // Fetch vendor data
  const { data: vendorData = [], isLoading: vendorLoading } = useQuery<VendorData[]>({
    queryKey: ["profit-analysis-by-vendor"],
    queryFn: async () => {
      const res = await fetch("/api/profit-analysis/by-vendor");
      if (!res.ok) throw new Error("Failed to fetch vendor data");
      return res.json();
    },
  });

  // Fetch color data
  const { data: colorData = [], isLoading: colorLoading } = useQuery<ColorData[]>({
    queryKey: ["profit-analysis-by-color"],
    queryFn: async () => {
      const res = await fetch("/api/profit-analysis/by-color");
      if (!res.ok) throw new Error("Failed to fetch color data");
      return res.json();
    },
  });

  // Manual recalculation mutation
  const recalculateMutation = useMutation({
    mutationFn: async () => {
      const res = await fetch("/api/profit-analysis/recalculate", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ force: true, scope: "all" }),
      });
      if (!res.ok) throw new Error("Failed to trigger recalculation");
      return res.json();
    },
    onSuccess: (data) => {
      setRecalcStatus({
        status: "processing",
        progress: 0,
        skus_processed: 0,
        total_skus: data.total_skus || 0,
      });

      // Poll for status every 2 seconds
      const pollInterval = setInterval(async () => {
        try {
          const res = await fetch(`/api/profit-analysis/recalculate/status/${data.job_id}`);
          const status: RecalculateStatus = await res.json();

          setRecalcStatus(status);

          if (status.status === "completed" || status.status === "error") {
            clearInterval(pollInterval);
            if (status.status === "completed") {
              // Refetch all data
              queryClient.invalidateQueries({ queryKey: ["profit-analysis-summary"] });
              queryClient.invalidateQueries({ queryKey: ["profit-opportunities"] });
            }
          }
        } catch (error) {
          clearInterval(pollInterval);
          setRecalcStatus((prev) => ({
            ...prev,
            status: "error",
            error_message: "Failed to check status",
          }));
        }
      }, 2000);
    },
    onError: (error) => {
      setRecalcStatus({
        status: "error",
        progress: 0,
        skus_processed: 0,
        total_skus: 0,
        error_message: error instanceof Error ? error.message : "Unknown error",
      });
    },
  });

  const handleRecalculate = () => {
    setShowRecalcModal(false);
    recalculateMutation.mutate();
  };

  const getUrgencyBadge = (urgency: string) => {
    const variants: Record<string, { variant: any; icon: string }> = {
      CRITICAL: { variant: "destructive", icon: "ðŸ”´" },
      LOW: { variant: "default", icon: "ðŸŸ¡" },
      MONITOR: { variant: "secondary", icon: "ðŸ”µ" },
      GOOD: { variant: "outline", icon: "ðŸŸ¢" },
      HEALTHY: { variant: "outline", icon: "âšª" },
    };

    const config = variants[urgency] || variants.MONITOR;

    return (
      <Badge variant={config.variant as any}>
        <span className="mr-1">{config.icon}</span>
        {urgency}
      </Badge>
    );
  };

  const getProfitabilityColor = (tier: string | null) => {
    if (!tier) return "text-gray-500";
    if (tier === "EXCELLENT") return "text-green-600";
    if (tier === "GOOD") return "text-blue-600";
    if (tier === "MARGINAL") return "text-yellow-600";
    return "text-red-600";
  };

  return (
    <div className="min-h-screen bg-background">
      <AppHeader />

      <main className="container mx-auto p-6 space-y-6">
        {/* Header */}
        <div className="flex flex-col md:flex-row justify-between items-start md:items-center gap-4">
        <div>
          <h1 className="text-3xl font-bold">Profit Analysis Dashboard</h1>
          <p className="text-sm text-gray-500 mt-1">
            Track and analyze profit opportunities across all SKUs
          </p>
        </div>

        <div className="flex flex-col gap-2">
          <Button
            onClick={() => setShowRecalcModal(true)}
            disabled={recalcStatus.status === "processing"}
            className="w-full md:w-auto"
          >
            <RefreshCw
              className={`mr-2 h-4 w-4 ${recalcStatus.status === "processing" ? "animate-spin" : ""}`}
            />
            Recalculate Now
          </Button>
          {summary && (
            <p className="text-xs text-gray-500 text-right">
              Last updated: {new Date(summary.last_updated).toLocaleString()}
            </p>
          )}
        </div>
      </div>

      {/* Summary Cards */}
      {summary && (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
          <Card>
            <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
              <CardTitle className="text-sm font-medium">Total Opportunity</CardTitle>
              <DollarSign className="h-4 w-4 text-muted-foreground" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold">{formatCurrency(summary.total_opportunity)}</div>
              <p className="text-xs text-muted-foreground">{summary.sku_count} SKUs</p>
            </CardContent>
          </Card>

          <Card>
            <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
              <CardTitle className="text-sm font-medium">Critical Opportunity</CardTitle>
              <AlertTriangle className="h-4 w-4 text-red-500" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-red-600">
                {formatCurrency(summary.critical_opportunity)}
              </div>
              <p className="text-xs text-muted-foreground">Stockout risk &lt;14 days</p>
            </CardContent>
          </Card>

          <Card>
            <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
              <CardTitle className="text-sm font-medium">SKUs Needing Action</CardTitle>
              <Package className="h-4 w-4 text-muted-foreground" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold">{summary.sku_count}</div>
              <p className="text-xs text-muted-foreground">Across all vendors</p>
            </CardContent>
          </Card>

          <Card>
            <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
              <CardTitle className="text-sm font-medium">Avg ROI</CardTitle>
              <TrendingUp className="h-4 w-4 text-green-500" />
            </CardHeader>
            <CardContent>
              <div className="text-2xl font-bold text-green-600">
                {summary.avg_roi.toFixed(1)}%
              </div>
              <p className="text-xs text-muted-foreground">Expected return</p>
            </CardContent>
          </Card>
        </div>
      )}

      {/* Recalculation Progress */}
      {recalcStatus.status === "processing" && (
        <Card className="bg-blue-50 border-blue-200">
          <CardContent className="pt-6">
            <div className="space-y-2">
              <div className="flex justify-between items-center">
                <p className="text-sm font-medium">
                  âŸ³ Recalculating profit opportunities...
                </p>
                <p className="text-sm text-gray-600">
                  {recalcStatus.skus_processed} / {recalcStatus.total_skus} SKUs
                </p>
              </div>
              <Progress value={recalcStatus.progress} className="h-2" />
              <p className="text-xs text-gray-500">
                This may take 30-60 seconds. Please don't close this page.
              </p>
            </div>
          </CardContent>
        </Card>
      )}

      {recalcStatus.status === "completed" && (
        <Card className="bg-green-50 border-green-200">
          <CardContent className="pt-6">
            <div className="flex items-start gap-3">
              <div className="text-2xl">âœ“</div>
              <div className="flex-1">
                <p className="font-medium text-green-900">Recalculation Complete!</p>
                <p className="text-sm text-green-700 mt-1">
                  Updated {recalcStatus.skus_processed} SKUs. Found {recalcStatus.opportunities_found} profit
                  opportunities totaling {formatCurrency(recalcStatus.total_opportunity || 0)}.
                </p>
              </div>
              <Button
                variant="ghost"
                size="sm"
                onClick={() => setRecalcStatus({ status: "idle", progress: 0, skus_processed: 0, total_skus: 0 })}
              >
                Dismiss
              </Button>
            </div>
          </CardContent>
        </Card>
      )}

      {/* Filters */}
      <Card>
        <CardHeader>
          <CardTitle className="text-lg">Filters</CardTitle>
        </CardHeader>
        <CardContent>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div>
              <label className="text-sm font-medium mb-2 block">Vendor</label>
              <Select value={vendorFilter} onValueChange={setVendorFilter}>
                <SelectTrigger>
                  <SelectValue placeholder="All vendors" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="all">All vendors</SelectItem>
                  <SelectItem value="Argonaut Nations">Argonaut Nations</SelectItem>
                  <SelectItem value="Ethika">Ethika</SelectItem>
                  {/* Add more vendors dynamically */}
                </SelectContent>
              </Select>
            </div>

            <div>
              <label className="text-sm font-medium mb-2 block">Color</label>
              <Select value={colorFilter} onValueChange={setColorFilter}>
                <SelectTrigger>
                  <SelectValue placeholder="All colors" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="all">All colors</SelectItem>
                  <SelectItem value="Black">Black</SelectItem>
                  <SelectItem value="Olive">Olive</SelectItem>
                  <SelectItem value="Ice Blue">Ice Blue</SelectItem>
                  {/* Add more colors dynamically */}
                </SelectContent>
              </Select>
            </div>

            <div>
              <label className="text-sm font-medium mb-2 block">Urgency</label>
              <Select value={urgencyFilter} onValueChange={setUrgencyFilter}>
                <SelectTrigger>
                  <SelectValue placeholder="All urgency levels" />
                </SelectTrigger>
                <SelectContent>
                  <SelectItem value="all">All levels</SelectItem>
                  <SelectItem value="CRITICAL">ðŸ”´ Critical</SelectItem>
                  <SelectItem value="LOW">ðŸŸ¡ Low</SelectItem>
                  <SelectItem value="MONITOR">ðŸ”µ Monitor</SelectItem>
                </SelectContent>
              </Select>
            </div>
          </div>
        </CardContent>
      </Card>

      {/* Main Content - Tabs */}
      <Tabs defaultValue="opportunities" className="space-y-4">
        <TabsList>
          <TabsTrigger value="opportunities">Top Opportunities</TabsTrigger>
          <TabsTrigger value="trends">Trends</TabsTrigger>
          <TabsTrigger value="vendors">By Vendor</TabsTrigger>
          <TabsTrigger value="colors">By Color</TabsTrigger>
        </TabsList>

        <TabsContent value="opportunities" className="space-y-4">
          <Card>
            <CardHeader>
              <CardTitle>Top Profit Opportunities</CardTitle>
              <CardDescription>
                SKUs with the highest profit potential based on current inventory and sales velocity
              </CardDescription>
            </CardHeader>
            <CardContent>
              {isLoading ? (
                <div className="text-center py-8 text-gray-500">Loading opportunities...</div>
              ) : opportunities.length === 0 ? (
                <div className="text-center py-8 text-gray-500">
                  No profit opportunities found with current filters
                </div>
              ) : (
                <div className="overflow-x-auto">
                  <Table>
                    <TableHeader>
                      <TableRow>
                        <TableHead>SKU</TableHead>
                        <TableHead>Style</TableHead>
                        <TableHead>Color</TableHead>
                        <TableHead>Size</TableHead>
                        <TableHead className="text-right">Profit Opp</TableHead>
                        <TableHead>Urgency</TableHead>
                        <TableHead className="text-right">Days Stock</TableHead>
                        <TableHead>Action</TableHead>
                      </TableRow>
                    </TableHeader>
                    <TableBody>
                      {opportunities.map((opp) => (
                        <TableRow key={opp.sku} className="cursor-pointer hover:bg-gray-50">
                          <TableCell className="font-mono text-xs">{opp.sku}</TableCell>
                          <TableCell className="font-medium">{opp.styleNumber}</TableCell>
                          <TableCell>{opp.color}</TableCell>
                          <TableCell className="whitespace-nowrap">
                            {opp.size}
                            {opp.inseam && ` X ${opp.inseam}`}
                          </TableCell>
                          <TableCell className="text-right font-bold">
                            {formatCurrency(parseFloat(opp.profitOpportunity))}
                          </TableCell>
                          <TableCell>{getUrgencyBadge(opp.urgencyLevel)}</TableCell>
                          <TableCell className="text-right">{opp.daysUntilStockout}</TableCell>
                          <TableCell>
                            <Badge variant="outline">{opp.recommendedAction}</Badge>
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                </div>
              )}
            </CardContent>
          </Card>
        </TabsContent>

        <TabsContent value="trends">
          <Card>
            <CardHeader>
              <CardTitle>Historical Trends</CardTitle>
              <CardDescription>Track profit opportunities over time</CardDescription>
            </CardHeader>
            <CardContent>
              {trendsLoading ? (
                <div className="text-center py-8 text-gray-500">Loading trends...</div>
              ) : trendsData.length === 0 ? (
                <div className="text-center py-12 text-gray-500">
                  No historical data available yet. Run the profit analysis recalculation to start tracking trends.
                </div>
              ) : (
                <div className="overflow-x-auto">
                  <Table>
                    <TableHeader>
                      <TableRow>
                        <TableHead>Date</TableHead>
                        <TableHead className="text-right">Total Opportunity</TableHead>
                        <TableHead className="text-right">Avg ROI</TableHead>
                        <TableHead className="text-right">SKU Count</TableHead>
                        <TableHead className="text-right">Critical SKUs</TableHead>
                      </TableRow>
                    </TableHeader>
                    <TableBody>
                      {trendsData.map((trend) => (
                        <TableRow key={trend.analysis_date}>
                          <TableCell className="font-medium">
                            {new Date(trend.analysis_date).toLocaleDateString()}
                          </TableCell>
                          <TableCell className="text-right font-bold">
                            {formatCurrency(trend.total_opportunity)}
                          </TableCell>
                          <TableCell className="text-right">
                            <span className="text-green-600 font-semibold">
                              {trend.avg_roi.toFixed(1)}%
                            </span>
                          </TableCell>
                          <TableCell className="text-right">{trend.sku_count}</TableCell>
                          <TableCell className="text-right">
                            <Badge variant="destructive">{trend.critical_count}</Badge>
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                </div>
              )}
            </CardContent>
          </Card>
        </TabsContent>

        <TabsContent value="vendors">
          <Card>
            <CardHeader>
              <CardTitle>Analysis by Vendor</CardTitle>
              <CardDescription>Profit opportunities grouped by vendor</CardDescription>
            </CardHeader>
            <CardContent>
              {vendorLoading ? (
                <div className="text-center py-8 text-gray-500">Loading vendor analysis...</div>
              ) : vendorData.length === 0 ? (
                <div className="text-center py-12 text-gray-500">
                  No vendor data available. Run profit analysis recalculation first.
                </div>
              ) : (
                <div className="overflow-x-auto">
                  <Table>
                    <TableHeader>
                      <TableRow>
                        <TableHead>Vendor</TableHead>
                        <TableHead className="text-right">Total Opportunity</TableHead>
                        <TableHead className="text-right">Avg ROI</TableHead>
                        <TableHead className="text-right">Avg Margin</TableHead>
                        <TableHead className="text-right">SKU Count</TableHead>
                        <TableHead className="text-right">Critical SKUs</TableHead>
                      </TableRow>
                    </TableHeader>
                    <TableBody>
                      {vendorData.map((vendor) => (
                        <TableRow key={vendor.vendor_name} className="cursor-pointer hover:bg-gray-50">
                          <TableCell className="font-medium">{vendor.vendor_name}</TableCell>
                          <TableCell className="text-right font-bold">
                            {formatCurrency(vendor.total_opportunity)}
                          </TableCell>
                          <TableCell className="text-right">
                            <span className={vendor.avg_roi >= 25 ? "text-green-600 font-semibold" : vendor.avg_roi >= 10 ? "text-blue-600" : "text-yellow-600"}>
                              {vendor.avg_roi.toFixed(1)}%
                            </span>
                          </TableCell>
                          <TableCell className="text-right">
                            {vendor.avg_margin.toFixed(1)}%
                          </TableCell>
                          <TableCell className="text-right">{vendor.sku_count}</TableCell>
                          <TableCell className="text-right">
                            {vendor.critical_skus > 0 ? (
                              <Badge variant="destructive">{vendor.critical_skus}</Badge>
                            ) : (
                              <span className="text-gray-400">0</span>
                            )}
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                </div>
              )}
            </CardContent>
          </Card>
        </TabsContent>

        <TabsContent value="colors">
          <Card>
            <CardHeader>
              <CardTitle>Analysis by Color</CardTitle>
              <CardDescription>Profit opportunities grouped by color</CardDescription>
            </CardHeader>
            <CardContent>
              {colorLoading ? (
                <div className="text-center py-8 text-gray-500">Loading color analysis...</div>
              ) : colorData.length === 0 ? (
                <div className="text-center py-12 text-gray-500">
                  No color data available. Run profit analysis recalculation first.
                </div>
              ) : (
                <div className="overflow-x-auto">
                  <Table>
                    <TableHeader>
                      <TableRow>
                        <TableHead>Color</TableHead>
                        <TableHead className="text-right">Total Opportunity</TableHead>
                        <TableHead className="text-right">Avg ROI</TableHead>
                        <TableHead className="text-right">Avg Velocity</TableHead>
                        <TableHead className="text-right">SKU Count</TableHead>
                        <TableHead className="text-right">Critical SKUs</TableHead>
                      </TableRow>
                    </TableHeader>
                    <TableBody>
                      {colorData.map((color) => (
                        <TableRow key={color.color} className="cursor-pointer hover:bg-gray-50">
                          <TableCell>
                            <div className="flex items-center gap-2">
                              <span className="font-medium">{color.color}</span>
                            </div>
                          </TableCell>
                          <TableCell className="text-right font-bold">
                            {formatCurrency(color.total_opportunity)}
                          </TableCell>
                          <TableCell className="text-right">
                            <span className={color.avg_roi >= 25 ? "text-green-600 font-semibold" : color.avg_roi >= 10 ? "text-blue-600" : "text-yellow-600"}>
                              {color.avg_roi.toFixed(1)}%
                            </span>
                          </TableCell>
                          <TableCell className="text-right">
                            {color.avg_velocity.toFixed(2)}/day
                          </TableCell>
                          <TableCell className="text-right">{color.sku_count}</TableCell>
                          <TableCell className="text-right">
                            {color.critical_skus > 0 ? (
                              <Badge variant="destructive">{color.critical_skus}</Badge>
                            ) : (
                              <span className="text-gray-400">0</span>
                            )}
                          </TableCell>
                        </TableRow>
                      ))}
                    </TableBody>
                  </Table>
                </div>
              )}
            </CardContent>
          </Card>
        </TabsContent>
      </Tabs>

      {/* Recalculation Confirmation Modal */}
      <Dialog open={showRecalcModal} onOpenChange={setShowRecalcModal}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Recalculate Profit Analysis?</DialogTitle>
            <DialogDescription className="space-y-2 pt-2">
              <p>
                This will recalculate profit opportunities for all active SKUs (500+ items).
              </p>
              <p>
                <strong>Estimated time:</strong> 30-60 seconds
              </p>
              <p className="text-xs text-gray-500">
                Note: The dashboard will remain functional during recalculation.
              </p>
            </DialogDescription>
          </DialogHeader>
          <DialogFooter>
            <Button variant="outline" onClick={() => setShowRecalcModal(false)}>
              Cancel
            </Button>
            <Button onClick={handleRecalculate}>Recalculate Now</Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>
      </main>
    </div>
  );
}
