const { Server } = require('socket.io');

function createSocketService() {
  let io = null;

  function init(httpServer, corsOrigin = '*') {
    io = new Server(httpServer, {
      cors: {
        origin: corsOrigin === '*' ? '*' : corsOrigin.split(','),
        methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE'],
      },
    });

    io.on('connection', (socket) => {
      socket.on('join_service', (payload) => {
        const serviceId =
          typeof payload === 'object' && payload !== null
            ? payload.serviceId ?? payload.service_id
            : payload;
        if (serviceId != null) {
          socket.join(`service:${serviceId}`);
        }
      });

      socket.on('leave_service', (payload) => {
        const serviceId =
          typeof payload === 'object' && payload !== null
            ? payload.serviceId ?? payload.service_id
            : payload;
        if (serviceId != null) {
          socket.leave(`service:${serviceId}`);
        }
      });

      socket.on('join_user', (payload) => {
        const userId =
          typeof payload === 'object' && payload !== null
            ? payload.userId ?? payload.user_id
            : payload;
        if (userId != null) {
          socket.join(`user:${userId}`);
        }
      });
    });

    return io;
  }

  function emitQueueUpdated(serviceId, payload = {}) {
    if (!io || serviceId == null) return;
    io.to(`service:${serviceId}`).emit('queue_updated', {
      service_id: Number(serviceId),
      ...payload,
      timestamp: new Date().toISOString(),
    });
  }

  function emitTokenCalled(serviceId, userId, payload = {}) {
    if (!io) return;
    const eventPayload = {
      service_id: Number(serviceId),
      user_id: Number(userId),
      ...payload,
      timestamp: new Date().toISOString(),
    };
    if (serviceId != null) {
      io.to(`service:${serviceId}`).emit('token_called', eventPayload);
    }
    if (userId != null) {
      io.to(`user:${userId}`).emit('token_called', eventPayload);
    }
  }

  function getIO() {
    return io;
  }

  return {
    init,
    emitQueueUpdated,
    emitTokenCalled,
    getIO,
  };
}

const defaultSocketService = createSocketService();

module.exports = {
  createSocketService,
  ...defaultSocketService,
};
