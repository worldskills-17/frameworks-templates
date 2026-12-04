require('dotenv').config({ quiet: true })
const { init } = require('./db')
const app = require('./app')

const port = process.env.PORT || 80

// Express 5 passes listen errors (e.g. EADDRINUSE) to this callback
app.listen(port, '0.0.0.0', (error) => {
  if (error) {
    throw error
  }
  console.log(`Listening on http://localhost:${port}`)
})

// Connect at start-up. The page answers even while the database is unreachable;
// each request then tries to connect again (see getDb in db.js)
init()
  .then(() => console.log('Connected to MongoDB'))
  .catch((err) => console.error('MongoDB connection failed:', err.message))
