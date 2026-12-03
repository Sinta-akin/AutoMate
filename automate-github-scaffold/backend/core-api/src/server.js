require('dotenv').config();
const app = require('./app');

const PORT = process.env.PORT || 8000;

app.listen(PORT, () => {
  console.log(`AutoMate Core API running on http://localhost:${PORT}`);
});
