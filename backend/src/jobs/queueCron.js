const cron = require('node-cron');
const config = require('../config/env');
const defaultQueueService = require('../services/queueService');

function startQueueJobs({ queueService = defaultQueueService } = {}) {
  // Every minute: auto-skip tokens left in 'called' past NO_SHOW_TIMEOUT_MINUTES
  const noShowTask = cron.schedule('* * * * *', async () => {
    try {
      const skipped = await queueService.autoSkipExpiredCalledTokens(
        config.noShowTimeoutMinutes
      );
      if (skipped.length > 0) {
        console.log(`Auto-skipped ${skipped.length} no-show token(s).`);
      }
    } catch (err) {
      console.error('No-show cron error:', err.message);
    }
  });

  // Daily at 00:05: clean up leftover uncompleted tokens from previous days
  const cleanupTask = cron.schedule('5 0 * * *', async () => {
    try {
      const cleaned = await queueService.closeExpiredDayTokens();
      if (cleaned.length > 0) {
        console.log(`Daily cleanup closed ${cleaned.length} stale token(s).`);
      }
    } catch (err) {
      console.error('Daily cleanup cron error:', err.message);
    }
  });

  return {
    stop() {
      noShowTask.stop();
      cleanupTask.stop();
    },
  };
}

module.exports = { startQueueJobs };
