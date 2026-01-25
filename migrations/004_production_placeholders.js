#!/usr/bin/env node
/**
 * Migration 004: Production Table Placeholders
 *
 * Creates placeholder tables for all production hrbnxbfdau tables that haven't
 * been fully migrated yet. This allows us to track what needs to be done and
 * provides a foundation for future migration work.
 *
 * Production tables status:
 *   MIGRATED (in 003_resources.js):
 *     - resource → resources
 *     - zipcodespostal → zip_codes
 *     - types → types
 *
 *   PLACEHOLDERS (this file):
 *     - volunteers → volunteers_legacy
 *     - hotlines → hotlines_legacy
 *     - And 50+ other operational tables
 *
 * Usage:
 *   node migrations/004_production_placeholders.js [--skip-sync]
 */

const mysql = require('mysql2/promise');
require('dotenv').config();

// Connection to NEW database (vccnode)
const newDbConfig = {
  host: process.env.DB_HOST,
  user: process.env.DB_USERNAME,
  password: process.env.DB_PASSWORD,
  database: 'vccnode',
  multipleStatements: true
};

// Connection to OLD database (hrbnxbfdau)
const oldDbConfig = {
  host: process.env.DB_HOST,
  user: 'root',
  password: 'BarbMassapequa99+',
  database: 'hrbnxbfdau'
};

/**
 * Production tables grouped by category
 * Status: 'migrated' | 'placeholder' | 'skip'
 */
const PRODUCTION_TABLES = {
  // =============================================
  // CORE DATA - Already migrated in 003
  // =============================================
  core: {
    resource: { status: 'migrated', target: 'resources', notes: 'Main resource directory' },
    zipcodespostal: { status: 'migrated', target: 'zip_codes', notes: 'ZIP code coordinates' },
    types: { status: 'migrated', target: 'types', notes: 'Resource type codes' },
  },

  // =============================================
  // VOLUNTEERS - Need migration
  // =============================================
  volunteers: {
    volunteers: { status: 'placeholder', target: 'volunteers_legacy', notes: '80 volunteer records' },
    volunteer_sessions: { status: 'placeholder', target: 'volunteer_sessions_legacy', notes: 'Session tracking' },
    volunteerlog: { status: 'placeholder', target: 'volunteer_log_legacy', notes: 'Activity log' },
    volunteerim: { status: 'placeholder', target: 'volunteer_im_legacy', notes: 'Instant messages' },
    volunteerschedule: { status: 'placeholder', target: 'volunteer_schedule_legacy', notes: 'Schedules' },
    volunteerschedulechanges: { status: 'placeholder', target: 'volunteer_schedule_changes_legacy', notes: 'Schedule changes' },
    volunteerschedulehistory: { status: 'placeholder', target: 'volunteer_schedule_history_legacy', notes: 'Schedule history' },
  },

  // =============================================
  // CALLS - Need migration
  // =============================================
  calls: {
    calllog: { status: 'placeholder', target: 'call_log_legacy', notes: 'Call records' },
    callers: { status: 'placeholder', target: 'callers_legacy', notes: 'Caller info' },
    callerhistory: { status: 'placeholder', target: 'caller_history_legacy', notes: 'Caller history' },
    callerhistory2: { status: 'skip', notes: 'Duplicate/backup table' },
    callerhistorybackup: { status: 'skip', notes: 'Backup table' },
    callcontrol: { status: 'placeholder', target: 'call_control_legacy', notes: 'Call control state' },
    callrouting: { status: 'placeholder', target: 'call_routing_legacy', notes: 'Routing rules' },
    callconflictlog: { status: 'placeholder', target: 'call_conflict_log_legacy', notes: 'Conflict tracking' },
    unknowncalls: { status: 'placeholder', target: 'unknown_calls_legacy', notes: 'Unidentified calls' },
  },

  // =============================================
  // CHAT - Need migration
  // =============================================
  chat: {
    chat: { status: 'placeholder', target: 'chat_legacy', notes: 'Chat sessions' },
    chatstatus: { status: 'placeholder', target: 'chat_status_legacy', notes: 'Chat status' },
    chattext: { status: 'placeholder', target: 'chat_text_legacy', notes: 'Chat messages' },
    chat_cleanup_log: { status: 'skip', notes: 'Maintenance log' },
  },

  // =============================================
  // GROUP CHAT - Need migration
  // =============================================
  groupchat: {
    groupchat: { status: 'placeholder', target: 'group_chat_legacy', notes: 'Group chat sessions' },
    groupchatim: { status: 'placeholder', target: 'group_chat_im_legacy', notes: 'Group messages' },
    groupchatrooms: { status: 'placeholder', target: 'group_chat_rooms_legacy', notes: 'Chat rooms' },
    groupchatstatus: { status: 'placeholder', target: 'group_chat_status_legacy', notes: 'Room status' },
    groupchattimeouts: { status: 'placeholder', target: 'group_chat_timeouts_legacy', notes: 'Timeout tracking' },
    groupchat_auth_tokens: { status: 'placeholder', target: 'group_chat_auth_tokens_legacy', notes: 'Auth tokens' },
  },

  // =============================================
  // HOTLINES & SCHEDULING - Need migration
  // =============================================
  hotlines: {
    hotlines: { status: 'placeholder', target: 'hotlines_legacy', notes: 'Hotline definitions' },
    hours: { status: 'placeholder', target: 'hours_legacy', notes: 'Operating hours' },
  },

  // =============================================
  // BLOCKING - Need migration
  // =============================================
  blocking: {
    blockedcallers: { status: 'placeholder', target: 'blocked_callers_legacy', notes: 'Blocked caller list' },
    blocklist: { status: 'placeholder', target: 'block_list_legacy', notes: 'Block rules' },
  },

  // =============================================
  // TRAINING - Need migration
  // =============================================
  training: {
    training_session_control: { status: 'placeholder', target: 'training_session_control_legacy', notes: 'Training sessions' },
    active_training_sessions: { status: 'placeholder', target: 'active_training_sessions_legacy', notes: 'Active training' },
  },

  // =============================================
  // ACTIVE STATUS - Likely runtime/temp tables
  // =============================================
  active: {
    active_users: { status: 'skip', notes: 'Runtime state - not persisted' },
    active_volunteer_sessions: { status: 'skip', notes: 'Runtime state - not persisted' },
  },

  // =============================================
  // RESOURCES - Additional tables
  // =============================================
  resources: {
    resourceeditlog: { status: 'placeholder', target: 'resource_edit_log_legacy', notes: 'Edit history' },
    resourcereview: { status: 'placeholder', target: 'resource_review_legacy', notes: 'Review queue' },
    resourceyouthblock: { status: 'placeholder', target: 'resource_youth_block_legacy', notes: 'Youth filtering' },
  },

  // =============================================
  // GEOGRAPHY - Additional tables
  // =============================================
  geography: {
    areacodes: { status: 'placeholder', target: 'area_codes_legacy', notes: 'Area code lookup' },
    regions: { status: 'placeholder', target: 'regions_legacy', notes: 'Region definitions' },
    uszips: { status: 'skip', notes: 'Duplicate of zipcodespostal' },
  },

  // =============================================
  // TWILIO INTEGRATION - Need migration
  // =============================================
  twilio: {
    twilioerrorlog: { status: 'placeholder', target: 'twilio_error_log_legacy', notes: 'Twilio errors' },
    twilioerrors: { status: 'placeholder', target: 'twilio_errors_legacy', notes: 'Error definitions' },
    twiliostatuslog: { status: 'placeholder', target: 'twilio_status_log_legacy', notes: 'Status callbacks' },
  },

  // =============================================
  // SYSTEM & LOGGING - Need migration
  // =============================================
  system: {
    systemmessages: { status: 'placeholder', target: 'system_messages_legacy', notes: 'System announcements' },
    errorlog: { status: 'placeholder', target: 'error_log_legacy', notes: 'Application errors' },
    logfile: { status: 'skip', notes: 'Debug logging - not needed' },
    stats: { status: 'placeholder', target: 'stats_legacy', notes: 'Usage statistics' },
    transactions: { status: 'placeholder', target: 'transactions_legacy', notes: 'Transaction log' },
  },

  // =============================================
  // BULK OPERATIONS - Need migration
  // =============================================
  bulk: {
    bulklog: { status: 'placeholder', target: 'bulk_log_legacy', notes: 'Bulk operation log' },
    bulksets: { status: 'placeholder', target: 'bulk_sets_legacy', notes: 'Bulk operation sets' },
  },
};

async function migrate() {
  console.log('='.repeat(60));
  console.log('Migration 004: Production Table Placeholders');
  console.log('='.repeat(60));

  const newDb = await mysql.createConnection(newDbConfig);
  const oldDb = await mysql.createConnection(oldDbConfig);

  try {
    // Count tables by status
    let migrated = 0, placeholders = 0, skipped = 0;

    for (const category of Object.values(PRODUCTION_TABLES)) {
      for (const table of Object.values(category)) {
        if (table.status === 'migrated') migrated++;
        else if (table.status === 'placeholder') placeholders++;
        else if (table.status === 'skip') skipped++;
      }
    }

    console.log(`\nProduction tables: ${migrated} migrated, ${placeholders} need placeholders, ${skipped} skipped\n`);

    // Process each category
    for (const [categoryName, tables] of Object.entries(PRODUCTION_TABLES)) {
      console.log(`\n[${categoryName.toUpperCase()}]`);

      for (const [sourceTable, config] of Object.entries(tables)) {
        if (config.status === 'migrated') {
          console.log(`   ${sourceTable} → ${config.target} (already migrated)`);
          continue;
        }

        if (config.status === 'skip') {
          console.log(`   ${sourceTable} → SKIP (${config.notes})`);
          continue;
        }

        // Get source table structure using SHOW CREATE TABLE for accuracy
        try {
          const [countResult] = await oldDb.query(`SELECT COUNT(*) as cnt FROM ${sourceTable}`);
          const rowCount = countResult[0].cnt;

          // Get the exact CREATE TABLE statement from the source
          const [createResult] = await oldDb.query(`SHOW CREATE TABLE ${sourceTable}`);
          let createSQL = createResult[0]['Create Table'];

          // Modify the CREATE TABLE statement for our placeholder
          // 1. Change table name
          createSQL = createSQL.replace(
            /CREATE TABLE `[^`]+`/,
            `CREATE TABLE IF NOT EXISTS \`${config.target}\``
          );

          // 2. Remove any DEFINER clauses (for views that might be treated as tables)
          createSQL = createSQL.replace(/DEFINER=`[^`]+`@`[^`]+`\s*/g, '');

          // 3. Add our migration tracking columns before the closing paren
          // Find the last ) before ENGINE or the end
          const engineMatch = createSQL.match(/\)\s*(ENGINE|$)/);
          if (engineMatch) {
            const insertPos = createSQL.lastIndexOf(')', engineMatch.index + 1);
            createSQL = createSQL.substring(0, insertPos) +
              `,\n  \`_migrated\` TINYINT(1) DEFAULT 0 COMMENT 'Flag: has this row been migrated to new schema?',\n  \`_migration_notes\` TEXT COMMENT 'Migration notes'` +
              createSQL.substring(insertPos);
          }

          // 4. Add table comment
          if (createSQL.includes('COMMENT=')) {
            createSQL = createSQL.replace(/COMMENT='[^']*'/, `COMMENT='Placeholder: ${config.notes}. Source: ${sourceTable}'`);
          } else {
            createSQL = createSQL.replace(/ENGINE=(\w+)/, `ENGINE=$1 COMMENT='Placeholder: ${config.notes}. Source: ${sourceTable}'`);
          }

          await newDb.query(createSQL);
          console.log(`   ${sourceTable} → ${config.target} (${rowCount.toLocaleString()} rows) - placeholder created`);

        } catch (err) {
          console.log(`   ${sourceTable} → ERROR: ${err.message}`);
        }
      }
    }

    // Summary
    console.log('\n' + '='.repeat(60));
    console.log('Migration 004 Complete');
    console.log('='.repeat(60));

    // List all placeholder tables created
    const [tables] = await newDb.query(`
      SELECT TABLE_NAME, TABLE_COMMENT
      FROM information_schema.TABLES
      WHERE TABLE_SCHEMA = 'vccnode'
        AND TABLE_NAME LIKE '%_legacy'
      ORDER BY TABLE_NAME
    `);

    console.log(`\nPlaceholder tables created: ${tables.length}`);
    for (const t of tables) {
      console.log(`   ${t.TABLE_NAME}`);
    }

    console.log('\nNext steps:');
    console.log('   1. Review placeholder tables and their source data');
    console.log('   2. Design new schema for each table as needed');
    console.log('   3. Create migration scripts to copy data');
    console.log('   4. Update application code to use new tables');

  } catch (error) {
    console.error('\nMigration failed:', error);
    process.exit(1);
  } finally {
    await newDb.end();
    await oldDb.end();
  }
}

migrate();
