#!/usr/bin/env node
/**
 * Dump production database from volunteerlogin.org
 */

const { Client } = require('ssh2');
const fs = require('fs');

const conn = new Client();
conn.on('ready', () => {
  console.log('SSH Connected - Starting full database dump...');
  console.log('This may take a few minutes...');

  // Dump entire database with structure and data
  conn.exec("mysqldump -u hrbnxbfdau -p'9zcMtcPYFs' hrbnxbfdau 2>/dev/null", (err, stream) => {
    if (err) throw err;

    let data = '';
    let size = 0;
    let lastReport = 0;

    stream.on('data', (chunk) => {
      data += chunk;
      size += chunk.length;
      if (size - lastReport > 1024*1024) {
        process.stdout.write('\rReceived: ' + (size/1024/1024).toFixed(1) + ' MB');
        lastReport = size;
      }
    }).on('close', () => {
      console.log('\nDump complete: ' + (data.length/1024/1024).toFixed(2) + ' MB');
      fs.writeFileSync('/tmp/production_full_dump.sql', data);
      console.log('Saved to /tmp/production_full_dump.sql');
      conn.end();
    });
  });
}).connect({
  host: 'volunteerlogin.org',
  port: 22,
  username: 'timtravelstead',
  password: 'BarbMassapequa99+'
});
