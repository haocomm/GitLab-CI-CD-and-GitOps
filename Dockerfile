# Multi-stage build for optimal image size and security
FROM node:18-alpine AS base

# Install security updates and required packages
RUN apk update && apk upgrade && \
    apk add --no-cache \
    dumb-init \
    curl && \
    rm -rf /var/cache/apk/*

# Create non-root user for security
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001

# Set working directory
WORKDIR /app

# Copy package files
COPY package*.json ./

# Development stage
FROM base AS development

# Install dev dependencies
RUN npm ci --include=dev

# Copy source code
COPY . .

# Switch to non-root user
USER nodejs

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:3000/health || exit 1

# Start the application
ENTRYPOINT ["dumb-init", "--"]
CMD ["npm", "run", "dev"]

# Production stage
FROM base AS production

# Install only production dependencies
RUN npm ci --only=production --ignore-scripts && npm cache clean --force

# Copy source code
COPY . .

# Change ownership to non-root user
RUN chown -R nodejs:nodejs /app

# Switch to non-root user
USER nodejs

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:3000/health || exit 1

# Set environment variables
ENV NODE_ENV=production
ENV PORT=3000

# Start the application
ENTRYPOINT ["dumb-init", "--"]
CMD ["node", "src/app.js"]

# Testing stage
FROM development AS test

# Run tests
RUN npm run test

# Security scanning stage
FROM base AS security

# Install security scanning tools
RUN npm install -g audit-ci semver

# Copy source code for security analysis
COPY . .

# Run security audits
RUN npm audit --audit-level=high

# Final stage - Select appropriate stage based on build argument
ARG BUILD_ENV=production
FROM ${BUILD_ENV} AS final