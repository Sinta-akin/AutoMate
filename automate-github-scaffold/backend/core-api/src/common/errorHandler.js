/**
 * Custom error class for HTTP errors with a specific status code.
 */
class AppError extends Error {
  constructor(message, statusCode = 500, errors = null) {
    super(message);
    this.statusCode = statusCode;
    this.errors = errors;
  }
}

/**
 * Global Express error-handling middleware.
 * Ensures all errors return a consistent JSON structure.
 */
function errorHandler(err, req, res, next) {
  // Handle Multer file-upload errors cleanly (e.g. file too large, wrong type)
  if (err.name === 'MulterError') {
    const message =
      err.code === 'LIMIT_FILE_SIZE'
        ? 'Image file size must be 5 MB or less.'
        : err.code === 'LIMIT_FILE_COUNT'
        ? 'Maximum 6 images can be uploaded at once.'
        : err.message;
    return res.status(400).json({ success: false, message });
  }

  const statusCode = err.statusCode || 500;
  const response = {
    success: false,
    message: err.message || 'Internal server error',
  };

  if (err.errors) {
    response.errors = err.errors;
  }

  if (statusCode >= 500) {
    console.error('[Error]', err);
  }

  return res.status(statusCode).json(response);
}

module.exports = {
  AppError,
  errorHandler,
};
