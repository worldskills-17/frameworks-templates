import express from 'express'
import cors from 'cors'
import { engine, dbStatus } from './db.js'

const app = express()
app.use(cors())

app.get('/', function (req, res) {
  res.send(`<div style="padding: 2rem; font-family: system-ui, sans-serif;"><h1 style="color: #68a063; font-size: 2rem; font-weight: bold;">Express.js - It works!</h1><p style="margin-top: 1rem; color: #666;">Your Express.js application is running successfully. Database: <code>${engine}</code> (see <code>/db-status</code>).</p></div>`)
})

app.get('/test', function (req, res, next) {
  res.json({msg: 'This is CORS-enabled for all origins!'})
})

app.get('/health', function (req, res) {
  res.type('text/plain').send('ok')
})

// Database engine and whether it answers (a database error is reported, not thrown)
app.get('/db-status', async function (req, res) {
  res.json(await dbStatus())
})

export default app;
