#!/usr/bin/env node
/**
 * Sync Production Database
 *
 * This script:
 * 1. Connects to volunteerlogin.org via SSH
 * 2. Dumps the production database
 * 3. Imports it into the local vccnode database
 *
 * Usage: node scripts/sync_production.js
 */

const { Client } = require('ssh2');
const fs = require('fs');
const { spawn } = require('child_process');
const path = require('path');

// Configuration
const SSH_CONFIG = {
  host: 'volunteerlogin.org',
  port: 22,
  username: 'timtravelstead',
  password: 'BarbMassapequa99+'
};

const REMOTE_DB = {
  user: 'hrbnxbfdau',
  password: '9zcMtcPYFs',
  database: 'hrbnxbfdau'
};

const LOCAL_DB = {
  user: 'root',
  password: 'BarbMassapequa99+',
  database: 'hrbnxbfdau'
};

const DUMP_FILE = '/tmp/production_dump.sql';

async function dumpProduction() {
  return new Promise((resolve, reject) => {
    const conn = new Client();
    const writeStream = fs.createWriteStream(DUMP_FILE);
    let size = 0;
    let lastReport = 0;

    console.log('Connecting to production server...');

    conn.on('ready', () => {
      console.log('SSH Connected - Starting database dump...');
      console.log('This may take several minutes for large databases...\n');

      const cmd = `mysqldump -u ${REMOTE_DB.user} -p'${REMOTE_DB.password}' ${REMOTE_DB.database} 2>/dev/null`;

      conn.exec(cmd, (err, stream) => {
        if (err) {
          reject(err);
          return;
        }

        stream.on('data', (chunk) => {
          writeStream.write(chunk);
          size += chunk.length;
          if (size - lastReport > 5 * 1024 * 1024) {
            process.stdout.write(`\rDumping: ${(size / 1024 / 1024).toFixed(1)} MB`);
            lastReport = size;
          }
        });

        stream.stderr.on('data', (data) => {
          // Ignore mysql password warning
        });

        stream.on('close', () => {
          writeStream.end();
          console.log(`\nDump complete: ${(size / 1024 / 1024).toFixed(2)} MB`);
          console.log(`Saved to: ${DUMP_FILE}`);
          conn.end();
          resolve(size);
        });
      });
    });

    conn.on('error', (err) => {
      reject(err);
    });

    conn.connect(SSH_CONFIG);
  });
}

async function importLocally() {
  return new Promise((resolve, reject) => {
    console.log('\nImporting into local database...');

    const mysql = spawn('mysql', [
      '-u', LOCAL_DB.user,
      `-p${LOCAL_DB.password}`,
      LOCAL_DB.database
    ]);

    const readStream = fs.createReadStream(DUMP_FILE);
    let imported = 0;

    readStream.on('data', (chunk) => {
      imported += chunk.length;
    });

    readStream.pipe(mysql.stdin);

    mysql.stderr.on('data', (data) => {
      const msg = data.toString();
      if (!msg.includes('Using a password')) {
        console.error('MySQL Error:', msg);
      }
    });

    mysql.on('close', (code) => {
      if (code === 0) {
        console.log(`Import complete: ${(imported / 1024 / 1024).toFixed(2)} MB processed`);
        resolve();
      } else {
        reject(new Error(`MySQL import failed with code ${code}`));
      }
    });
  });
}

async function verifySync() {
  return new Promise((resolve, reject) => {
    console.log('\nVerifying sync...');

    const mysql = spawn('mysql', [
      '-u', LOCAL_DB.user,
      `-p${LOCAL_DB.password}`,
      LOCAL_DB.database,
      '-e',
      `SELECT
        (SELECT COUNT(*) FROM resource) as total_resources,
        (SELECT COUNT(*) FROM resource WHERE CLOSED='N') as open_resources,
        (SELECT COUNT(*) FROM resource WHERE CLOSED='N' AND GeoAccuracy IS NOT NULL AND GeoAccuracy != '' AND GeoAccuracy != 'undefined') as with_geo,
        (SELECT COUNT(*) FROM volunteers) as volunteers,
        (SELECT COUNT(*) FROM types) as types`
    ]);

    let output = '';
    mysql.stdout.on('data', (data) => {
      output += data.toString();
    });

    mysql.on('close', (code) => {
      console.log('\nLocal database stats:');
      console.log(output);
      resolve();
    });
  });
}

async function main() {
  console.log('='.repeat(60));
  console.log('Production Database Sync');
  console.log('='.repeat(60));
  console.log(`Source: ${SSH_CONFIG.host}:${REMOTE_DB.database}`);
  console.log(`Target: localhost:${LOCAL_DB.database}`);
  console.log('='.repeat(60) + '\n');

  try {
    await dumpProduction();
    await importLocally();
    await verifySync();

    console.log('\n' + '='.repeat(60));
    console.log('Sync completed successfully!');
    console.log('='.repeat(60));
  } catch (err) {
    console.error('\nSync failed:', err.message);
    process.exit(1);
  }
}

main();
