import { EventEmitter } from 'events';
import { Client } from 'pg';
import { env } from './env';
import { q } from './db';

/**
 * The chat's live channel.
 *
 * The app used to ask the API every four seconds whether anything had arrived:
 * a request per coach per four seconds for news that usually is not there. A
 * message now wakes the stream instead. The write announces itself on a
 * Postgres channel, every API instance listens on that channel, and each open
 * stream writes the message to the coach it belongs to.
 *
 * Postgres carries it rather than an in-process emitter on purpose: it keeps
 * working when Render runs more than one instance, and it needs no extra service
 * or key. The listening connection sits outside the pool, because a LISTEN
 * client is held open for the life of the process.
 */

export interface ChatSignal {
  clientId: string;
  coachId: string;
  messageId: string;
  /** The message row as the chat returns it, so a stream needs no second read. */
  message: Record<string, unknown>;
}

const CHANNEL = 'fitclub_chat_message';
const bus = new EventEmitter();
bus.setMaxListeners(0);

let listener: Client | null = null;
let connecting: Promise<void> | null = null;

/**
 * Announce a new message. Called by every write that creates one.
 *
 * The message is already stored when this runs, and the app keeps its fallback
 * poll, so a failed announcement is logged and never thrown into the send.
 */
export async function announceChatMessage(signal: ChatSignal): Promise<void> {
  try {
    await q('select pg_notify($1, $2)', [CHANNEL, JSON.stringify(signal)]);
  } catch (error: any) {
    console.error('[live] announce failed', error?.message || error);
  }
}

/**
 * Hand a signal to the streams watching for it. The Postgres listener calls
 * this; a test calls it directly, which is the whole seam.
 */
export function deliverChatSignal(signal: ChatSignal): void {
  bus.emit('message', signal);
}

/** Listen on [fn] until the returned function is called. */
export function onChatMessage(fn: (signal: ChatSignal) => void): () => void {
  bus.on('message', fn);
  return () => {
    bus.off('message', fn);
  };
}

async function connect(): Promise<void> {
  const client = new Client({
    connectionString: env.databaseUrl,
    ssl: env.databaseSsl ? { rejectUnauthorized: false } : undefined,
    application_name: 'fitclub-api-live',
  });
  client.on('notification', (note) => {
    if (note.channel !== CHANNEL || !note.payload) return;
    try {
      deliverChatSignal(JSON.parse(note.payload) as ChatSignal);
    } catch (error: any) {
      console.error('[live] bad payload', error?.message || error);
    }
  });
  client.on('error', (error) => {
    console.error('[live] listener dropped', error.message);
    listener = null;
    // Without the listener there are no live messages. Retry, and let the app's
    // own fallback poll cover the gap in the meantime.
    const retry = setTimeout(() => void startLiveChannel(), 5000);
    if (typeof retry.unref === 'function') retry.unref();
  });
  await client.connect();
  await client.query(`listen ${CHANNEL}`);
  listener = client;
  console.log('[live] listening for chat messages');
}

/** Start the listener. Safe to call more than once. */
export function startLiveChannel(): Promise<void> {
  if (listener) return Promise.resolve();
  if (connecting) return connecting;
  connecting = connect()
    .catch((error: any) => {
      console.error('[live] could not listen', error?.message || error);
    })
    .finally(() => {
      connecting = null;
    });
  return connecting;
}

export async function stopLiveChannel(): Promise<void> {
  const client = listener;
  listener = null;
  if (client) await client.end().catch(() => undefined);
}
