const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const rateLimit = require('express-rate-limit');
const healthcheck = require('express-healthcheck');
const pino = require('pino');
const pretty = require('pino-pretty');

// Configure logger
const logger = pino(pretty({
  colorize: true,
  translateTime: 'HH:MM:ss Z',
  ignore: 'pid,hostname'
}));

// Create Express app
const app = express();

// Security middleware
app.use(helmet());
app.use(cors());

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // limit each IP to 100 requests per windowMs
  message: 'Too many requests from this IP, please try again later.'
});
app.use(limiter);

// Body parsing middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Health check endpoint
app.use('/health', healthcheck());

// Application routes
app.get('/', (req, res) => {
  logger.info('Root endpoint accessed');
  res.json({
    message: 'GitLab CI/CD and GitOps Application',
    version: process.env.APP_VERSION || '1.0.0',
    environment: process.env.NODE_ENV || 'development',
    timestamp: new Date().toISOString(),
    commit: process.env.CI_COMMIT_SHA || 'local'
  });
});

app.get('/api/info', (req, res) => {
  logger.info('Info endpoint accessed');
  res.json({
    application: {
      name: 'GitLab CI/CD GitOps Demo',
      version: process.env.APP_VERSION || '1.0.0',
      environment: process.env.NODE_ENV || 'development'
    },
    deployment: {
      commit: process.env.CI_COMMIT_SHA || 'local',
      branch: process.env.CI_COMMIT_REF_NAME || 'local',
      pipeline: process.env.CI_PIPELINE_ID || 'local'
    },
    system: {
      nodeVersion: process.version,
      platform: process.platform,
      uptime: process.uptime()
    }
  });
});

app.post('/api/data', (req, res) => {
  logger.info('Data endpoint accessed', { data: req.body });

  if (!req.body || Object.keys(req.body).length === 0) {
    return res.status(400).json({
      error: 'No data provided',
      message: 'Request body cannot be empty'
    });
  }

  res.json({
    success: true,
    received: req.body,
    processed: true,
    timestamp: new Date().toISOString()
  });
});

// Error handling middleware
app.use((err, req, res, next) => {
  logger.error('Unhandled error', { error: err.message, stack: err.stack });
  res.status(500).json({
    error: 'Internal Server Error',
    message: 'An unexpected error occurred'
  });
});

// 404 handler
app.use((req, res) => {
  logger.warn('Route not found', { path: req.path });
  res.status(404).json({
    error: 'Not Found',
    message: 'The requested resource was not found'
  });
});

const PORT = process.env.PORT || 3000;

app.listen(PORT, '0.0.0.0', () => {
  logger.info(`Server running on port ${PORT}`);
  logger.info(`Environment: ${process.env.NODE_ENV || 'development'}`);
  logger.info(`Application version: ${process.env.APP_VERSION || '1.0.0'}`);
});

module.exports = app;