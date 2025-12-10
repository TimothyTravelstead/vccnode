const { query, transaction } = require('../config/database');

// Helper to get a single row
async function queryOne(sql, params = []) {
  const rows = await query(sql, params);
  return rows[0] || null;
}

// Helper to check if record exists
async function exists(table, column, value) {
  const [row] = await query(
    `SELECT 1 FROM ?? WHERE ?? = ? LIMIT 1`,
    [table, column, value]
  );
  return !!row;
}

// Helper for INSERT and return insertId
async function insert(sql, params = []) {
  const [result] = await query(sql, params);
  return result.insertId;
}

// Helper for UPDATE/DELETE and return affectedRows
async function modify(sql, params = []) {
  const [result] = await query(sql, params);
  return result.affectedRows;
}

module.exports = {
  query,
  queryOne,
  exists,
  insert,
  modify,
  transaction
};
