// Dump every table of a Postgres database to one JSON file.
// Usage: node dump_db.js "<connection-url>" "<out-file>"
const fs = require('fs');
const { Client } = require('pg');

async function main() {
  const url = process.argv[2];
  const out = process.argv[3];
  // Supabase's pooler hands out a certificate chain node does not trust by
  // default, and the sslmode in the URL overrides the explicit ssl option, so
  // the mode is stripped and the connection is told to accept the chain.
  const clean = url.replace(/[?&]sslmode=[^&]*/g, '');
  const client = new Client({ connectionString: clean, ssl: { rejectUnauthorized: false } });
  await client.connect();

  const tables = await client.query(
    `select table_schema, table_name from information_schema.tables
      where table_type = 'BASE TABLE'
        and table_schema not in ('pg_catalog', 'information_schema')
      order by table_schema, table_name`,
  );

  const dump = { takenAt: new Date().toISOString(), tables: {} };
  const summary = [];
  for (const row of tables.rows) {
    const fq = `${row.table_schema}.${row.table_name}`;
    const data = await client.query(`select * from ${row.table_schema}.${row.table_name}`);
    dump.tables[fq] = data.rows;
    summary.push(`${fq}: ${data.rows.length}`);
  }

  // Column definitions, so a restore can recreate the shape even without the
  // migrations that made it.
  const columns = await client.query(
    `select table_schema, table_name, column_name, data_type, is_nullable, column_default
       from information_schema.columns
      where table_schema not in ('pg_catalog', 'information_schema')
      order by table_schema, table_name, ordinal_position`,
  );
  dump.columns = columns.rows;

  fs.writeFileSync(out, JSON.stringify(dump));
  console.log(summary.join('\n'));
  console.log('TOTAL_TABLES=' + tables.rows.length);
  console.log('TOTAL_ROWS=' + Object.values(dump.tables).reduce((n, rows) => n + rows.length, 0));
  await client.end();
}

main().catch((err) => {
  console.error('DUMP_FAILED:', err.message);
  process.exit(1);
});
