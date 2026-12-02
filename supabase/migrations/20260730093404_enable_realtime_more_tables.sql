/*
# Enable realtime for additional tables

1. Changes
- Adds daily_saves, referral_bonuses, and withdrawals to the supabase_realtime publication
- so the user dashboard updates live when daily saves are recorded, referral bonuses change,
  or withdrawal status changes.
2. Security
- No RLS or policy changes. Realtime respects existing RLS policies.
*/

ALTER PUBLICATION supabase_realtime ADD TABLE daily_saves;
ALTER PUBLICATION supabase_realtime ADD TABLE referral_bonuses;
ALTER PUBLICATION supabase_realtime ADD TABLE withdrawals;
