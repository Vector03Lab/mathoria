Mathoria v0.11b — frontend recovery for v0.10 / v0.11 / v0.11a.
This update contains uniquely named frontend modules to prevent mixed cached files.
No config or database changes.

1. Extract archive over project root. Keep old files and config.js.
2. Upload index.html in root, all eight *-011b.js files to js/, main-011b.css to css/.
   Prefer one commit; if uploading separately, upload index.html last.
3. Wait for GitHub Pages publication. Refresh. Header must say v0.11b.
4. Check home Arcade card, enter, test game; return home.
5. Enter pet room, tap tail twice; fox head must not turn or mirror.
   Tap Play, verify arcade opens, return to room.

If the Arcade opens but the server returns an error, check in Supabase:
select to_regprocedure('public.mathoria_arcade(text,text,uuid,integer,jsonb)') as arcade_function;
NULL = previous 011_arcade.sql migration still needed. Do not re-run it if present.
If needed, run the previous 011_arcade.sql then smoke_011.sql. Do not reset the DB.

Local verification: test suite + mock student navigation from the real entry module.
No production login, no actual PostgreSQL or visual browser test of new code.
