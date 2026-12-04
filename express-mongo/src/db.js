const { MongoClient, ObjectId } = require('mongodb')

// The server starts the container with MONGO_URI (the same address is in
// DATABASE_URL), e.g. mongodb://user:pass@host:27017/db?authSource=admin with the
// password percent-encoded, plus MONGO_HOST, MONGO_DB, MONGO_USER and MONGO_PASS.
// The image's .env holds the same values from the build; variables set on the
// container take precedence (dotenv does not override them).
const connectionUrl = process.env.MONGO_URI || process.env.DATABASE_URL
if (!connectionUrl) {
  throw new Error('MONGO_URI is not set (expected in .env or the environment)')
}

let connecting = null

// The database (MONGO_DB if set, else the one named in the address), connected on
// first use. Once connected, the driver reconnects by itself after an outage; a
// client whose first connection failed stays closed, so the next call starts a new
// one. The database server is shared by every module, so the pool is kept small.
const getDb = () => {
  if (!connecting) {
    const client = new MongoClient(connectionUrl, { maxPoolSize: 5 })
    connecting = client.connect()
      .then(() => client.db(process.env.MONGO_DB || undefined))
      .catch((err) => {
        connecting = null
        throw err
      })
  }
  return connecting
}

const init = getDb

const insertItem = async (item) => {
  const collection = (await getDb()).collection('items')
  return collection.insertOne(item)
}

const getItems = async () => {
  const collection = (await getDb()).collection('items')
  return collection.find({}).toArray()
}

const updateQuantity = async (id, quantity) => {
  const collection = (await getDb()).collection('items')
  return collection.updateOne({ _id: new ObjectId(id) }, { $inc: { quantity } })
}

// { database, connected, error? } for GET /db-status: one round trip to the server
const dbStatus = async () => {
  try {
    await (await getDb()).command({ ping: 1 })
    return { database: 'mongo', connected: true }
  } catch (err) {
    return { database: 'mongo', connected: false, error: err.message }
  }
}

module.exports = { init, getDb, insertItem, getItems, updateQuantity, dbStatus }
