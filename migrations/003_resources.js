#!/usr/bin/env node
/**
 * Migration 003: Resources and ZIP Codes
 *
 * Migrates resource database and ZIP code postal data from old schema to new.
 *
 * Source (volunteerlogin.org:hrbnxbfdau via SSH):
 *   - resource: ~45,000 rows of LGBTQ+ resource listings
 *   - zipcodespostal: ~80,000 rows of ZIP code coordinates
 *   - types: Category type definitions
 *   - volunteers: Volunteer records
 *
 * Target (vccnode):
 *   - resources: Normalized resource table with cleaner column names
 *   - zip_codes: ZIP code lookup with coordinates
 *   - resource_categories: Category definitions (new table)
 *   - types: Type definitions
 *
 * Usage:
 *   node migrations/003_resources.js [--skip-sync]
 *
 * Options:
 *   --skip-sync    Skip the production database sync (use existing local data)
 *
 * This script:
 * 1. Syncs production database from volunteerlogin.org (unless --skip-sync)
 * 2. Creates new tables in vccnode database
 * 3. Copies and transforms data from hrbnxbfdau
 * 4. Reports migration statistics
 */

const mysql = require('mysql2/promise');
const { Client } = require('ssh2');
const fs = require('fs');
const { spawn } = require('child_process');
require('dotenv').config();

// Production server configuration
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

const DUMP_FILE = '/tmp/production_dump.sql';

// Connection to NEW database (vccnode)
const newDbConfig = {
  host: process.env.DB_HOST,
  user: process.env.DB_USERNAME,
  password: process.env.DB_PASSWORD,
  database: 'vccnode',
  multipleStatements: true
};

// Connection to OLD database (hrbnxbfdau) - READ ONLY for migration
const oldDbConfig = {
  host: process.env.DB_HOST,
  user: 'root',
  password: 'BarbMassapequa99+',
  database: 'hrbnxbfdau'
};

// Local database for import
const LOCAL_DB = {
  user: 'root',
  password: 'BarbMassapequa99+',
  database: 'hrbnxbfdau'
};

/**
 * Dump production database from volunteerlogin.org via SSH
 */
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

        stream.stderr.on('data', () => {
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

/**
 * Import dump into local database
 */
async function importLocally() {
  return new Promise((resolve, reject) => {
    console.log('\nImporting into local database...');

    const mysqlProc = spawn('mysql', [
      '-u', LOCAL_DB.user,
      `-p${LOCAL_DB.password}`,
      LOCAL_DB.database
    ]);

    const readStream = fs.createReadStream(DUMP_FILE);
    let imported = 0;

    readStream.on('data', (chunk) => {
      imported += chunk.length;
    });

    readStream.pipe(mysqlProc.stdin);

    mysqlProc.stderr.on('data', (data) => {
      const msg = data.toString();
      if (!msg.includes('Using a password')) {
        console.error('MySQL Error:', msg);
      }
    });

    mysqlProc.on('close', (code) => {
      if (code === 0) {
        console.log(`Import complete: ${(imported / 1024 / 1024).toFixed(2)} MB processed`);
        resolve();
      } else {
        reject(new Error(`MySQL import failed with code ${code}`));
      }
    });
  });
}

/**
 * Sync production database from volunteerlogin.org
 */
async function syncProduction() {
  console.log('='.repeat(60));
  console.log('Step 0: Sync Production Database');
  console.log('='.repeat(60));
  console.log(`Source: ${SSH_CONFIG.host}:${REMOTE_DB.database}`);
  console.log(`Target: localhost:${LOCAL_DB.database}`);
  console.log('='.repeat(60) + '\n');

  await dumpProduction();
  await importLocally();

  console.log('\nProduction sync complete!\n');
}

async function migrate() {
  const skipSync = process.argv.includes('--skip-sync');

  // Step 0: Sync from production (unless skipped)
  if (!skipSync) {
    await syncProduction();
  } else {
    console.log('Skipping production sync (--skip-sync flag provided)\n');
  }

  console.log('='.repeat(60));
  console.log('Migration 003: Resources and ZIP Codes');
  console.log('='.repeat(60));

  const newDb = await mysql.createConnection(newDbConfig);
  const oldDb = await mysql.createConnection(oldDbConfig);

  try {
    // ========================================
    // Step 1: Create new tables
    // ========================================
    console.log('\n[1/5] Creating new tables...');

    await newDb.query(`
      -- Resource categories (extracted from TYPE1-TYPE8 codes)
      CREATE TABLE IF NOT EXISTS resource_categories (
        id INT AUTO_INCREMENT PRIMARY KEY,
        code VARCHAR(10) NOT NULL UNIQUE,
        name VARCHAR(100) NOT NULL,
        parent_code VARCHAR(10) DEFAULT NULL,
        description TEXT,
        sort_order INT DEFAULT 0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );

      -- ZIP codes with coordinates
      CREATE TABLE IF NOT EXISTS zip_codes (
        id INT AUTO_INCREMENT PRIMARY KEY,
        zip VARCHAR(20) NOT NULL,
        city VARCHAR(100),
        state VARCHAR(50),
        country VARCHAR(50) DEFAULT 'US',
        latitude DECIMAL(10, 7),
        longitude DECIMAL(10, 7),
        x DECIMAL(15, 12),
        y DECIMAL(15, 12),
        z DECIMAL(15, 12),
        location_type VARCHAR(20) DEFAULT 'PRIMARY',
        location_text VARCHAR(255),
        INDEX idx_zip (zip),
        INDEX idx_city_state (city, state),
        INDEX idx_coords (latitude, longitude)
      );

      -- Resources (LGBTQ+ service providers)
      CREATE TABLE IF NOT EXISTS resources (
        id INT AUTO_INCREMENT PRIMARY KEY,
        legacy_idnum VARCHAR(20),
        name VARCHAR(255) NOT NULL,
        name2 VARCHAR(255),
        address1 VARCHAR(255),
        address2 VARCHAR(255),
        city VARCHAR(100),
        state VARCHAR(50),
        zip VARCHAR(20),
        country VARCHAR(50),
        phone VARCHAR(50),
        phone_ext VARCHAR(20),
        toll_free VARCHAR(50),
        fax VARCHAR(50),
        email VARCHAR(255),
        website VARCHAR(255),
        website2 VARCHAR(255),
        website3 VARCHAR(255),
        contact_name VARCHAR(255),
        description TEXT,
        notes TEXT,
        type1 VARCHAR(35),
        type2 VARCHAR(35),
        type3 VARCHAR(35),
        type4 VARCHAR(35),
        type5 VARCHAR(35),
        type6 VARCHAR(35),
        type7 VARCHAR(35),
        type8 VARCHAR(35),
        latitude DECIMAL(10, 7),
        longitude DECIMAL(10, 7),
        x DECIMAL(15, 12),
        y DECIMAL(15, 12),
        z DECIMAL(15, 12),
        geo_accuracy VARCHAR(30),
        is_national BOOLEAN DEFAULT FALSE,
        is_local BOOLEAN DEFAULT FALSE,
        is_closed BOOLEAN DEFAULT FALSE,
        is_non_lgbt BOOLEAN DEFAULT FALSE,
        hide_address BOOLEAN DEFAULT FALSE,
        edit_date DATE,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
        INDEX idx_zip (zip),
        INDEX idx_city_state (city, state),
        INDEX idx_type1 (type1),
        INDEX idx_national (is_national),
        INDEX idx_country (country),
        INDEX idx_closed (is_closed),
        FULLTEXT idx_name (name, name2)
      );
    `);
    console.log('   Tables created successfully');

    // Clear existing data for fresh migration
    console.log('   Clearing existing data...');
    await newDb.query('SET FOREIGN_KEY_CHECKS = 0');
    await newDb.query('TRUNCATE TABLE resources');
    await newDb.query('TRUNCATE TABLE zip_codes');
    await newDb.query('TRUNCATE TABLE resource_categories');
    await newDb.query('SET FOREIGN_KEY_CHECKS = 1');
    console.log('   Existing data cleared');

    // ========================================
    // Step 2: Migrate categories
    // ========================================
    console.log('\n[2/5] Inserting resource categories...');

    const categories = [
      ['AA', 'AA/12-Step', null],
      ['AN', 'Anti-Violence', null],
      ['BU', 'Business/Career', null],
      ['CO', 'Community Center', null],
      ['CU', 'Cultural', null],
      ['ED', 'Education', null],
      ['FA', 'Family/Parenting', null],
      ['FI', 'Financial', null],
      ['HE', 'Health/Medical', null],
      ['HI', 'HIV/AIDS', null],
      ['HO', 'Hotline/Helpline', null],
      ['HOU', 'Housing', null],
      ['LE', 'Legal', null],
      ['ME', 'Media', null],
      ['MH', 'Mental Health', null],
      ['PO', 'Political', null],
      ['PR', 'Professional', null],
      ['PU', 'Publications', null],
      ['RE', 'Religious', null],
      ['SE', 'Senior', null],
      ['SO', 'Social/Support', null],
      ['SP', 'Sports/Recreation', null],
      ['ST', 'Students/Youth', null],
      ['SU', 'Substance Abuse', null],
      ['TR', 'Transgender', null],
      ['TRA', 'Travel', null],
      ['WO', 'Women', null]
    ];

    for (let i = 0; i < categories.length; i++) {
      const [code, name, parent] = categories[i];
      await newDb.query(
        `INSERT IGNORE INTO resource_categories (code, name, parent_code, sort_order) VALUES (?, ?, ?, ?)`,
        [code, name, parent, i + 1]
      );
    }
    console.log(`   Inserted ${categories.length} categories`);

    // ========================================
    // Step 3: Migrate ZIP codes
    // ========================================
    console.log('\n[3/5] Migrating ZIP codes...');

    // Check current counts
    const [[{ oldCount: oldZipCount }]] = await oldDb.query(
      'SELECT COUNT(*) as oldCount FROM zipcodespostal'
    );
    console.log(`   Source: ${oldZipCount.toLocaleString()} ZIP codes`);

    // Migrate in batches
    const batchSize = 5000;
    let offset = 0;
    let totalZips = 0;

    while (true) {
      const [rows] = await oldDb.query(`
        SELECT Zip, City, State, Country, latitude, longitude, x, y, z,
               locationtype, locationText
        FROM zipcodespostal
        LIMIT ? OFFSET ?
      `, [batchSize, offset]);

      if (rows.length === 0) break;

      const values = rows.map(r => [
        r.Zip, r.City, r.State, r.Country || 'US',
        r.latitude, r.longitude, r.x, r.y, r.z,
        r.locationtype || 'PRIMARY', r.locationText
      ]);

      await newDb.query(`
        INSERT IGNORE INTO zip_codes
        (zip, city, state, country, latitude, longitude, x, y, z, location_type, location_text)
        VALUES ?
      `, [values]);

      totalZips += rows.length;
      offset += batchSize;
      process.stdout.write(`   Migrated ${totalZips.toLocaleString()} ZIP codes...\r`);
    }
    console.log(`\n   Completed: ${totalZips.toLocaleString()} ZIP codes migrated`);

    // ========================================
    // Step 4: Migrate resources
    // ========================================
    console.log('\n[4/5] Migrating resources...');

    const [[{ oldCount: oldResourceCount }]] = await oldDb.query(
      'SELECT COUNT(*) as oldCount FROM resource'
    );
    console.log(`   Source: ${oldResourceCount.toLocaleString()} resources`);

    offset = 0;
    let totalResources = 0;

    while (true) {
      const [rows] = await oldDb.query(`
        SELECT idnum, name, name2, address1, address2, city, state,
               linkableZip as zip, Country, phone, EXT, hotline, fax,
               internet, wwweb, wwweb2, wwweb3, contact, descript, Note,
               Type1, Type2, Type3, Type4, Type5, Type6, Type7, Type8,
               latitude, longitude, x, y, z, GeoAccuracy,
               CNATIONAL, Local, Closed, NonLGBT, GIVE_ADDR, edate
        FROM resource
        LIMIT ? OFFSET ?
      `, [batchSize, offset]);

      if (rows.length === 0) break;

      const values = rows.map(r => [
        r.idnum?.toString().trim(),
        r.name?.trim() || '',
        r.name2?.trim(),
        r.address1?.trim(),
        r.address2?.trim(),
        r.city?.trim(),
        r.state?.trim(),
        r.zip?.trim(),
        r.Country?.trim() || null,
        r.phone?.trim(),
        r.EXT?.trim(),
        r.hotline?.trim(),
        r.fax?.trim(),
        r.internet?.trim(),
        r.wwweb?.trim(),
        r.wwweb2?.trim(),
        r.wwweb3?.trim(),
        r.contact?.trim(),
        r.descript?.trim(),
        r.Note?.trim(),
        r.Type1?.trim(),
        r.Type2?.trim(),
        r.Type3?.trim(),
        r.Type4?.trim(),
        r.Type5?.trim(),
        r.Type6?.trim(),
        r.Type7?.trim(),
        r.Type8?.trim(),
        r.latitude,
        r.longitude,
        r.x,
        r.y,
        r.z,
        // Convert 'undefined' string to null for geo_accuracy
        (r.GeoAccuracy && r.GeoAccuracy !== 'undefined' && r.GeoAccuracy !== '') ? r.GeoAccuracy : null,
        r.CNATIONAL === 'Y',
        r.Local === 'Y',
        r.Closed === 'Y',
        r.NonLGBT === 'Y',
        // GIVE_ADDR='Y' means "hide address" (address is private/unavailable)
        // GIVE_ADDR='N' means "address is available to share" (the default for 99.6% of records)
        r.GIVE_ADDR === 'Y',
        r.edate
      ]);

      await newDb.query(`
        INSERT IGNORE INTO resources
        (legacy_idnum, name, name2, address1, address2, city, state, zip, country,
         phone, phone_ext, toll_free, fax, email, website, website2, website3,
         contact_name, description, notes,
         type1, type2, type3, type4, type5, type6, type7, type8,
         latitude, longitude, x, y, z, geo_accuracy,
         is_national, is_local, is_closed, is_non_lgbt, hide_address, edit_date)
        VALUES ?
      `, [values]);

      totalResources += rows.length;
      offset += batchSize;
      process.stdout.write(`   Migrated ${totalResources.toLocaleString()} resources...\r`);
    }
    console.log(`\n   Completed: ${totalResources.toLocaleString()} resources migrated`);

    // ========================================
    // Verification
    // ========================================
    // ========================================
    // Step 5: Migrate types table
    // ========================================
    console.log('\n[5/5] Migrating types table...');

    // Create types table if not exists
    await newDb.query(`
      CREATE TABLE IF NOT EXISTS types (
        id INT AUTO_INCREMENT PRIMARY KEY,
        mytype VARCHAR(50) NOT NULL UNIQUE,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    `);
    await newDb.query('TRUNCATE TABLE types');

    const [typeRows] = await oldDb.query('SELECT DISTINCT mytype FROM types ORDER BY mytype');
    for (const row of typeRows) {
      if (row.mytype && row.mytype.trim()) {
        await newDb.query('INSERT IGNORE INTO types (mytype) VALUES (?)', [row.mytype.trim()]);
      }
    }
    console.log(`   Migrated ${typeRows.length} types`);

    // ========================================
    // Verification
    // ========================================
    console.log('\n' + '='.repeat(60));
    console.log('Migration Complete - Verification');
    console.log('='.repeat(60));

    const [[{ newZipCount }]] = await newDb.query('SELECT COUNT(*) as newZipCount FROM zip_codes');
    const [[{ newResourceCount }]] = await newDb.query('SELECT COUNT(*) as newResourceCount FROM resources');
    const [[{ catCount }]] = await newDb.query('SELECT COUNT(*) as catCount FROM resource_categories');
    const [[{ typeCount }]] = await newDb.query('SELECT COUNT(*) as typeCount FROM types');
    const [[{ openCount }]] = await newDb.query('SELECT COUNT(*) as openCount FROM resources WHERE is_closed = 0');
    const [[{ closedCount }]] = await newDb.query('SELECT COUNT(*) as closedCount FROM resources WHERE is_closed = 1');
    const [[{ geoCount }]] = await newDb.query('SELECT COUNT(*) as geoCount FROM resources WHERE geo_accuracy IS NOT NULL');

    console.log(`\nNew vccnode database:`);
    console.log(`   resource_categories: ${catCount} rows`);
    console.log(`   types: ${typeCount} rows`);
    console.log(`   zip_codes: ${newZipCount.toLocaleString()} rows`);
    console.log(`   resources: ${newResourceCount.toLocaleString()} rows`);
    console.log(`      - Open: ${openCount.toLocaleString()}`);
    console.log(`      - Closed: ${closedCount.toLocaleString()}`);
    console.log(`      - With geo_accuracy: ${geoCount.toLocaleString()}`);

    console.log('\nMigration successful!');

  } catch (error) {
    console.error('\nMigration failed:', error);
    process.exit(1);
  } finally {
    await newDb.end();
    await oldDb.end();
  }
}

migrate();
