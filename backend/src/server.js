const http = require('http');
const config = require('./config/env');
const { pool } = require('./config/db');
const { initFirebase } = require('./config/firebase');
const { createApp } = require('./app');
const socketService = require('./services/socketService');
const { startQueueJobs } = require('./jobs/queueCron');

async function startServer() {
  initFirebase();

  const app = createApp();
  const server = http.createServer(app);
  socketService.init(server, config.corsOrigin);
  const jobs = startQueueJobs();

  server.listen(config.port, () => {
    console.log(`QueueEase API listening on port ${config.port}`);
  });

  const shutdown = async () => {
    console.log('Shutting down QueueEase server...');
    jobs.stop();
    server.close(async () => {
      await pool.end();
      process.exit(0);
    });
  };

  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

startServer().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
