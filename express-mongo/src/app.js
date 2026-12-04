const express = require('express')
const cors = require('cors')
const routes = require('./routes')
const { dbStatus } = require('./db')

const app = express()
app.use(cors())
// Built-in JSON body parser (Express 5 bundles body-parser 2)
app.use(express.json())

app.get('/', (req, res) => {
  res.send('<div style="padding: 2rem; font-family: system-ui, sans-serif;"><h1 style="color: #4DB33D; font-size: 2rem; font-weight: bold;">Express + MongoDB - It works!</h1><p style="margin-top: 1rem; color: #666;">Your Express + MongoDB application is running successfully. Try <code>GET /items</code> or <code>/db-status</code>.</p></div>')
})

app.get('/health', (req, res) => {
  res.type('text/plain').send('ok')
})

// Whether MongoDB answers (a database error is reported, not thrown)
app.get('/db-status', async (req, res) => {
  res.json(await dbStatus())
})

app.use(routes)

module.exports = app
