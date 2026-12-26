import fs from 'node:fs';
import pg from 'pg';
const url = fs.readFileSync('/tmp/dburl.txt','utf8').trim().replace(/[?&]sslmode=[^&]*/g,'');
const db = new pg.Client({ connectionString: url, ssl: { rejectUnauthorized: false } });
await db.connect();
const t = await db.query(`select table_name from information_schema.tables where table_schema='api' order by 1`);
console.log('TABLES:', t.rows.map(r=>r.table_name).join(', '));
await db.end();
