const express = require('express');
const cors = require('cors');
const vehicleRoutes = require('./modules/vehicles/vehicle.routes');
const { errorHandler } = require('./common/errorHandler');

const app = express();

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({
    success: true,
    service: 'automate-core-api',
    status: 'ok',
  });
});

// Feature routes: Vehicle Rental Listings
app.use('/api/vehicles', vehicleRoutes);

// 404 handler for unknown routes
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `Route not found: ${req.method} ${req.originalUrl}`,
  });
});

// Centralized error handler
app.use(errorHandler);

module.exports = app;
