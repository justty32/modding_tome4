-- Dialogue, chat and Escape paths are isolated: each may wait for external input.
local D, T = rawget(_G, "__tome_director"), rawget(_G, "__tome_director").__selftest
local DUMMY = {type="humanoid", subtype="human", name="測試演員", display='@', color=colors.WHITE, faction="allied-kingdoms", max_life=1000, life_rating=20, body={INVEN=10}, autolevel="warrior", level_range={1,nil}, exp_worth=0, stats={str=10,dex=10,con=10}, ai="tactical"}
local function done(s) for _,e in ipairs(s.spawned) do if e and not e.dead and e.x then e:die(nil) end end; T.summary() end
D.scene("selftest-say", {title="台詞框驗證",steps={
 {t="fn",fn=function(dir,s) T.reset();s.turn=game.turn;game:registerTimer(4/30,function() local d=game.dialogs and game.dialogs[#game.dialogs];T.check("say.dialog_opened",d and d.chat);T.check("say.blocked",dir.cur and dir.cur.blocked);if d then game:unregisterDialog(d) end end) end},
 {t="spawn",tag="SAYDUMMY",at={dx=2,dy=0},entity=DUMMY},{t="say",who="SAYDUMMY",text="對話框驗證。"},{t="fn",fn=function(_,s) T.check("say.resumed",true);T.check("say.no_turn_cost",game.turn==s.turn) end},
},on_end=function(s,why) T.check("say.reason_finish",why=="finish",why);done(s) end})
D.scene("selftest-chat", {title="對話步驟驗證",steps={{t="fn",fn=function() T.reset() end},{t="chat",who="player",chat="director+director-test"},{t="fn",fn=function() T.check("chat.resumed",true) end},{t="wait",ms=200}},on_end=function(s,why) T.check("chat.reason_finish",why=="finish",why);done(s) end})
D.scene("selftest-skip", {title="跳過驗證",steps={{t="spawn",tag="SKIPDUMMY",at={dx=2,dy=0},entity=DUMMY},{t="wait",ms=120000},{t="fn",fn=function() T.check("skip.should_not_reach",false) end}},on_end=function(s,why) local a=s.cast.SKIPDUMMY;T.check("skip.reason",why=="skip",why);T.check("skip.ai_restored",a and a.ai=="tactical");done(s) end})
