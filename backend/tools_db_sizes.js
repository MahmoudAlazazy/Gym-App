const { Client } = require('pg');

async function main() {
  const url = process.argv[2].replace(/[?&]sslmode=[^&]*/g, '');
  const client = new Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
  await client.connect();
  const sizes = await client.query(`
    select schemaname as schema, relname as table,
           pg_total_relation_size(quote_ident(schemaname) || '.' || quote_ident(relname)) as bytes
      from pg_stat_user_tables
     where schemaname = 'api'
     order by bytes desc
     limit 20`);
  for (const r of sizes.rows) {
    console.log(`${r.schema}.${r.table} ${(Number(r.bytes) / 1024 / 1024).toFixed(1)}MB`);
  }
  const counts = await client.query(`
    select schemaname, relname, n_live_tup
      from pg_stat_user_tables where schemaname = 'api' order by n_live_tup desc limit 25`);
  for (const r of counts.rows) {
    console.log(`rows ${r.schemaname}.${r.relname}=${r.n_live_tup}`);
  }
  await client.end();
}
main().catch((e) => { console.error('FAILED:', e.message); process.exit(1); });
