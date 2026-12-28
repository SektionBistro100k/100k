import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { PGlite } from "@electric-sql/pglite";

test("tidszon, dubbletter, album, streak och topplista", async () => {
  const db = new PGlite();
  await db.exec(readFileSync("supabase/migrations/0001_init.sql", "utf8"));
  await db.exec("insert into members(telegram_user_id) values (1),(2)");
  const add = (msg: number, user: number, at: string, source = "bot", group: string | null = null) =>
    db.query("insert into photos(chat_id,message_id,user_id,sent_at,source,media_group_id) values (-5,$1,$2,$3,$4,$5) on conflict do nothing",
      [msg, user, at, source, group]);
  await add(1, 1, "2026-03-28T23:30:00Z");            // 29 mars svensk tid
  await add(2, 1, "2026-03-29T22:30:00Z");            // 30 mars (sommartid)
  await add(2, 1, "2026-03-29T22:30:00Z");            // samma meddelande igen
  await add(900, 1, "2026-03-29T22:30:00Z", "import"); // samma bild ur exporten
  await add(3, 2, "2026-03-30T10:00:00Z", "bot", "a");
  await add(4, 2, "2026-03-30T10:00:00Z", "bot", "a");

  const s = await db.query<{ length: number }>("select length::int from streaks where user_id=1");
  assert.deepEqual(s.rows, [{ length: 2 }]);
  const l = await db.query("select user_id::int, total::int, place::int from leaderboard('2026-03-01','2026-03-31') order by user_id");
  assert.deepEqual(l.rows, [{ user_id: 1, total: 2, place: 1 }, { user_id: 2, total: 1, place: 2 }]);
});
