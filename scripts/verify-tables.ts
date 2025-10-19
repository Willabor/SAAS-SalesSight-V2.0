import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!);

async function verifyTables() {
  console.log('🔍 Verifying profit analysis tables...\n');

  try {
    // Check if tables exist
    const tablesQuery = `
      SELECT table_name
      FROM information_schema.tables
      WHERE table_schema = 'public'
        AND table_name IN ('sku_financial_data', 'vendor_pricing', 'sku_profit_analysis')
      ORDER BY table_name;
    `;

    const tables = await sql(tablesQuery);

    console.log('✅ Tables found in database:');
    tables.forEach((table: any) => {
      console.log(`   - ${table.table_name}`);
    });
    console.log('');

    // Get row counts for each table
    if (tables.length > 0) {
      console.log('📊 Row counts:');

      for (const table of tables) {
        const countResult = await sql(`SELECT COUNT(*) as count FROM ${table.table_name}`);
        console.log(`   - ${table.table_name}: ${countResult[0].count} rows`);
      }
      console.log('');
    }

    // Get column information for each table
    if (tables.length > 0) {
      console.log('📋 Table structures:');
      console.log('');

      for (const table of tables) {
        const columnsQuery = `
          SELECT column_name, data_type, is_nullable
          FROM information_schema.columns
          WHERE table_schema = 'public' AND table_name = '${table.table_name}'
          ORDER BY ordinal_position;
        `;

        const columns = await sql(columnsQuery);
        console.log(`   ${table.table_name}:`);
        columns.forEach((col: any) => {
          console.log(`      - ${col.column_name} (${col.data_type}, ${col.is_nullable === 'YES' ? 'nullable' : 'not null'})`);
        });
        console.log('');
      }
    }

    // Check for missing tables
    const expectedTables = ['sku_financial_data', 'vendor_pricing', 'sku_profit_analysis'];
    const foundTableNames = tables.map((t: any) => t.table_name);
    const missingTables = expectedTables.filter(t => !foundTableNames.includes(t));

    if (missingTables.length > 0) {
      console.log('⚠️  Missing tables:');
      missingTables.forEach(table => {
        console.log(`   - ${table}`);
      });
      console.log('');
    } else {
      console.log('✅ All required tables exist!\n');
    }

  } catch (error) {
    console.error('❌ Error verifying tables:', error);
    process.exit(1);
  }
}

verifyTables();
