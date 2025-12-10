module.exports = {
  apps: [{
    name: 'vccnode',
    script: 'src/index.js',
    instances: 1,
    exec_mode: 'fork',
    env: {
      NODE_ENV: 'development',
      PORT: 3000
    },
    env_production: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    // Graceful restart
    kill_timeout: 5000,
    wait_ready: true,
    listen_timeout: 10000,
    // Logging
    error_file: './logs/error.log',
    out_file: './logs/out.log',
    merge_logs: true,
    log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
    // Restart on memory limit
    max_memory_restart: '500M',
    // Watch for changes in development
    watch: false,
    ignore_watch: ['node_modules', 'logs', 'oldFiles']
  }]
};
