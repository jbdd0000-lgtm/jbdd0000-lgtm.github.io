-- local-lang-extra.lua (2026-10-30): the text sprite labels and the scene sign TextMeshes, shipped in the language
-- pack as extra.lua (sha256-checked like every pack file) and loaded by local-lang.lua M.load with its helpers (M.ctx),
-- so they stay out of the fixed-size main.lua loader (145,758 bytes) and change with a pack update.
local ctx = ...
local M, UE, L, K, CHAR, hooks = ctx.M, ctx.UE, ctx.L, ctx.K, ctx.CHAR, ctx.hooks
-- TWGUARD: Traditional pack guard. Redirect update check to our server before it overwrites ja pack.
do
    local TW = M.twGuard or {}
    M.twGuard = TW
    TW.orig = TW.orig or NARUTO_SERVER_URL
    TW.base = 'https://jbdd0000-lgtm.github.io'
    if M.code == 'ja' and TW.orig ~= nil then
        NARUTO_SERVER_URL = TW.base
        TW.restoreAt = (UE.Time and UE.Time.realtimeSinceStartup or 0) + 90
        TW.nextCheck = (UE.Time and UE.Time.realtimeSinceStartup or 0) + 10
        TW.abortUntil = (UE.Time and UE.Time.realtimeSinceStartup or 0) + 180
        pcall(UE.Debug.Log, 'TWGUARD redirect on')
    end
    function TW.restore()
        if TW.orig ~= nil and NARUTO_SERVER_URL == TW.base then
            NARUTO_SERVER_URL = TW.orig
            pcall(UE.Debug.Log, 'TWGUARD redirect restored')
            if M.wallet and M.wallet.refresh then pcall(M.wallet.refresh) end
        end
        TW.restoreAt = nil
    end
    function TW.abortLang()
        local n = 0
        for r in pairs(M.inflight or {}) do
            pcall(function()
                local u = tostring(r.url)
                if string.find(u, '/local-game/lang/', 1, true) and not string.find(u, 'jbdd0000-lgtm.github.io', 1, true) then
                    r:Abort(); n = n + 1
                end
            end)
        end
        if n > 0 then pcall(UE.Debug.Log, 'TWGUARD aborted lang requests ' .. n) end
        return n
    end
    TW.abortLang()
    function TW.redownload()
        if TW.busy then return end
        TW.busy = true
        local IO = CS.System.IO
        local dir = (M.dir or (UE.Application.persistentDataPath .. '/naruto-lang')) .. '/ja'
        local files = {'boot-1.80.tsv','boot.tsv','extra.lua','font-body-ios.assetbundle','font-body.assetbundle','font-title-ios.assetbundle','font-title.assetbundle','fragments.tsv','manifest.json','short.tsv','strings.tsv','templates.tsv','textsprites.tsv','ui-btn-login.png','ui-btn-register.png','ui-community.png','ui-dollar.png','ui-loginatlas-90-zh.png','ui-loginatlas-c3-zh.png','ui-scene-60300006.png','ui-title-login.png','ui-title-register.png','widths.tsv'}
        local i = 0
        local function step()
            i = i + 1
            if i > #files then TW.busy = false; pcall(UE.Debug.Log,'TWGUARD redownload done')
                local reloaded = false
                if M.load then reloaded = pcall(M.load, M.code) or pcall(M.load) end
                if not reloaded then
                    local flag = UE.Application.persistentDataPath .. '/naruto-twguard-restarted.txt'
                    if not IO.File.Exists(flag) then pcall(IO.File.WriteAllText, flag, '1'); if M.restart then pcall(M.restart) end end
                end
                return end
            local name = files[i]
            local r = UE.Networking.UnityWebRequest.Get(TW.base .. '/local-game/lang/ja/' .. name)
            r.timeout = 120
            M.inflight = M.inflight or {}; M.inflight[r] = true
            r:SendWebRequest():completed('+', function(_)
                pcall(function()
                    if r.responseCode == 200 then
                        pcall(IO.Directory.CreateDirectory, dir)
                        IO.File.WriteAllBytes(dir .. '/' .. name, r.downloadHandler.data)
                    end
                end)
                M.inflight[r] = nil
                pcall(function() r:Dispose() end)
                step()
            end)
        end
        step()
    end
    function TW.check()
        if M.code ~= 'ja' then return end
        local IO = CS.System.IO
        local path = (M.dir or (UE.Application.persistentDataPath .. '/naruto-lang')) .. '/ja/strings.tsv'
        local ok, txt = pcall(function() if IO.File.Exists(path) then return IO.File.ReadAllText(path) end end)
        if ok and txt and string.find(txt, '波風湊', 1, true) then
            pcall(IO.File.Delete, UE.Application.persistentDataPath .. '/naruto-twguard-restarted.txt')
        elseif ok and txt then
            pcall(UE.Debug.Log, 'TWGUARD pack overwritten, redownloading')
            TW.redownload()
        end
    end
end

-- cn1221 (user 21/12): Simplified Chinese with every feature of this file. The APK bootstrap skips the "zh" pack (no
-- download, no extra.lua), so Chinese players get the pack "cn": the game's own Chinese (no translations, the game's
-- fonts and art) plus what this file adds. M.tc = the code for this file's text tables (cn reads their zh entries);
-- M.zhArt = keep the Chinese art (no text-sprite labels / translated-layout tweaks, as zh). The language list shows
-- 简体中文 as cn, and the boot screens go back to the original Chinese for cn (M.boot as zh).
function M.tcOf(c) if c == 'cn' then return 'zh' end return c end
M.tc = M.tcOf(M.code)
M.zhArt = M.code == 'cn'
-- (cn1221b) an APK built before 1080080006 knows only "zh" (its Java LanguageBootstrap.CODES): a "cn" written there
-- reverts to the device language on the restart, so that APK keeps 简体中文 = zh (the plain original Chinese).
-- No such class (iOS, the original APK + local Lua) = cn.
function M.cnOk()
    if M._cnOk ~= nil then return M._cnOk end
    local res = true
    pcall(function()
        if UE.Application.platform ~= UE.RuntimePlatform.Android then return end
        local J, Z = CS.UnityEngine.AndroidJNI, CS.System.IntPtr.Zero
        J.PushLocalFrame(16)
        pcall(function()
            local c = J.FindClass('com/naruto/local/LanguageBootstrap')
            if J.ExceptionOccurred() ~= Z then J.ExceptionClear(); return end
            if c == Z then return end
            local m = J.GetStaticMethodID(c, 'supported', '(Ljava/lang/String;)Z')
            if J.ExceptionOccurred() ~= Z then J.ExceptionClear(); return end
            local a = CS.System.Array.CreateInstance(typeof(CS.UnityEngine.jvalue), 1)
            local v = CS.UnityEngine.jvalue(); v.l = J.NewStringUTF('cn'); a[0] = v
            local r = J.CallStaticBooleanMethod(c, m, a)
            if J.ExceptionOccurred() ~= Z then J.ExceptionClear(); return end
            res = r and true or false
        end)
        J.PopLocalFrame(Z)
    end)
    M._cnOk = res
    pcall(UE.Debug.Log, 'NarutoLang cnOk ' .. tostring(res))
    return res
end
-- cnold1221 (user 21/12: on the old APK vi -> 简体中文 -> vi changed nothing): its LanguageActivity rewrites an unknown
-- "cn" in naruto-lang.txt with the choice it remembers (SharedPreferences "shinobi-language", key "language") before
-- Unity starts. Lua reads "cn" fine (pack, extra.lua), so on that APK choosing 简体中文 also removes the remembered
-- choice (then Java keeps the file and skips its boot patch: the original Chinese boot screens), and choosing another
-- language remembers it again.
function M.javaLang(code)
    local done = false
    pcall(function()
        if UE.Application.platform ~= UE.RuntimePlatform.Android then return end
        local J, Z = CS.UnityEngine.AndroidJNI, CS.System.IntPtr.Zero
        J.PushLocalFrame(32)
        pcall(function()
            local function args(...)
                local t = {...}
                local a = CS.System.Array.CreateInstance(typeof(CS.UnityEngine.jvalue), #t)
                for i, x in ipairs(t) do
                    local v = CS.UnityEngine.jvalue()
                    if type(x) == 'number' then v.i = x else v.l = x end
                    a[i - 1] = v
                end
                return a
            end
            local function chk() if J.ExceptionOccurred() ~= Z then J.ExceptionClear(); error('jni') end end
            local up = J.FindClass('com/unity3d/player/UnityPlayer'); chk()
            local act = J.GetStaticObjectField(up, J.GetStaticFieldID(up, 'currentActivity', 'Landroid/app/Activity;')); chk()
            local get = J.GetMethodID(J.GetObjectClass(act), 'getSharedPreferences', '(Ljava/lang/String;I)Landroid/content/SharedPreferences;'); chk()
            local sp = J.CallObjectMethod(act, get, args(J.NewStringUTF('shinobi-language'), 0)); chk()
            local ed = J.CallObjectMethod(sp, J.GetMethodID(J.GetObjectClass(sp), 'edit', '()Landroid/content/SharedPreferences$Editor;'), args()); chk()
            local ec = J.GetObjectClass(ed)
            if code then
                J.CallObjectMethod(ed, J.GetMethodID(ec, 'putString', '(Ljava/lang/String;Ljava/lang/String;)Landroid/content/SharedPreferences$Editor;'),
                    args(J.NewStringUTF('language'), J.NewStringUTF(code)))
            else
                J.CallObjectMethod(ed, J.GetMethodID(ec, 'remove', '(Ljava/lang/String;)Landroid/content/SharedPreferences$Editor;'), args(J.NewStringUTF('language')))
            end
            chk()
            done = J.CallBooleanMethod(ed, J.GetMethodID(ec, 'commit', '()Z'), args()); chk()
        end)
        J.PopLocalFrame(Z)
    end)
    pcall(UE.Debug.Log, 'NarutoLang javaLang ' .. tostring(code) .. ' ' .. tostring(done))
    return done
end
pcall(function()
    if not M.cnOk() and not M.chooseCnOld and M.choose then
        M.chooseCnOld = M.choose
        M.choose = function(code, ...)
            if code ~= M.code and string.match(tostring(code), '^%l%l%l?$') then M.javaLang(code ~= 'cn' and code ~= 'zh' and code or nil) end
            return M.chooseCnOld(code, ...)
        end
    end
end)
pcall(function()
    for i, c in ipairs(M.langs) do if c == 'zh' then M.langs[i] = 'cn' end end
    M.names.cn = '简体中文'
    M.CONFIRM.cn = M.CONFIRM.cn or '切换为简体中文？游戏将重新启动。'
    M.WORD.cn = M.WORD.cn or M.WORD.zh
    if not M.bootCn then
        M.bootCn = M.boot
        M.boot = function(code, ...) code = code or M.code; if code == 'cn' then code = 'zh' end return M.bootCn(code, ...) end
    end
end)
-- 2026-11-15: <persistentDataPath>/naruto-prof.txt turns on hook timing (logcat "NarutoProf" every 2 s: name=seconds/calls).
do local ok, on = pcall(CS.System.IO.File.Exists, UE.Application.persistentDataPath .. '/naruto-prof.txt'); M.prof = ok and on and (M.prof or {}) or nil end
local RT = UE.Time
function M.pnow() return M.prof and RT.realtimeSinceStartup end
function M.pt(name, t0)
    local p = M.prof
    if not (p and t0) then return end
    local e = p[name]; if not e then e = {0, 0}; p[name] = e end
    e[1] = e[1] + RT.realtimeSinceStartup - t0; e[2] = e[2] + 1
end
function M.pflush()
    local p = M.prof
    if not p then return end
    local now = RT.realtimeSinceStartup
    if now < (M.pnext or 0) then return end
    M.pnext = now + 2
    local parts = {}
    for k, e in pairs(p) do if e[2] > 0 then parts[#parts + 1] = string.format('%s=%.3f/%d', k, e[1], e[2]) end end
    if #parts > 0 then pcall(UE.Debug.Log, 'NarutoProf ' .. table.concat(parts, ' ')) end
    for k in pairs(p) do p[k] = nil end
end
local translate, packFont, shortOf, warn = ctx.translate, ctx.packFont, ctx.shortOf, ctx.warn
local find, gsub, sub, match, format = string.find, string.gsub, string.sub, string.match, string.format
-- ios1209: the pack fonts font-<key>.assetbundle are Android bundles (iOS loads nothing from them: Thai / Vietnamese fell
-- back to the game font). On iPhone, packFont (main.lua, caches M.fonts[key]) gets font-<key>-ios.assetbundle of the same
-- pack instead (build_ios_font_pack.py), loaded lazily through M.fonts' __index; a false cached by an earlier failed load
-- of the Android file is cleared.
if UE.Application.platform == UE.RuntimePlatform.IPhonePlayer and type(M.fonts) == 'table' then
    local F = M.fonts
    for _, k in ipairs({'title', 'body', 'brush'}) do if rawget(F, k) == false then rawset(F, k, nil) end end
    if not (getmetatable(F) or {}).iosFonts then
        setmetatable(F, {iosFonts = true, __index = function(t, key)
            if type(key) ~= 'string' or not match(key, '^%a+$') then return nil end
            local code = M.loaded or M.code
            local ok, f = pcall(function()
                local ab = UE.AssetBundle.LoadFromFile(M.dir .. '/' .. code .. '/font-' .. key .. '-ios.assetbundle')
                local l = ab and ab:LoadAllAssets(typeof(UE.Font))
                return l and l.Length > 0 and l[0] or nil
            end)
            if not ok then pcall(warn, 'iosfont', f) end
            if ok and f then rawset(t, key, f); return f end
            return nil
        end})
    end
end
-- 2026-10-30 (user): text sprites. A sprite that is only Chinese text on a transparent ground (wenzi-*, button and
-- tab captions; textsprites.tsv in the pack, made by the textsprites tool from the image manifest) is hidden and a
-- label of the same box shows its text in the player's language (pack font, the sprite's fill / outline colours), so
-- every language reads natively without translated images. M.tsp[atlas .. '/' .. sprite] = {zh, vertical, fill,
-- outline, opx}; M.tspOf[sprite id] = its label. zh (M.active false) keeps the sprites.
-- (2026-10-31: M.tspOf / M.tspSp / M.tspHid survive a pack reload, so the labels made before it are found again)
M.tsp = {}
M.tspOf, M.tspSp, M.tspHid = M.tspOf or {}, M.tspSp or {}, M.tspHid or {}
M.tspEdge = M.tspEdge or {} -- sprite id -> {sprite, tries}: a caption laid out off the screen's left edge (th2)
local S = CS.UISprite
local function colour(hex, a)
    hex = hex and (gsub(hex, '^#', ''))
    if not hex or #hex < 6 then return nil end
    return UE.Color(tonumber(sub(hex, 1, 2), 16) / 255, tonumber(sub(hex, 3, 4), 16) / 255, tonumber(sub(hex, 5, 6), 16) / 255, a or 1)
end
function M.loadTextSprites(text)
    M.tsp = {}
    M.tspAll = CS.System.IO.File.Exists(UE.Application.persistentDataPath .. '/naruto-tsp-all.txt')
    local n = 0
    for line in (text or ''):gmatch('[^\n]+') do
        local c = {}
        for f in (line .. '\t'):gmatch('([^\t]*)\t') do c[#c + 1] = f end
        if c[1] ~= 'atlas' and c[3] and c[3] ~= '' then
            M.tsp[c[1] .. '/' .. c[2]] = {zh = c[3], vertical = c[4] == 'vertical', fill = c[6], outline = c[7],
                opx = tonumber(c[8]) or 1, btn = c[4] == 'button', tag = c[4] == 'tag', box = c[12] and c[12] ~= '' and {tonumber(c[9]), tonumber(c[10]), tonumber(c[11]),
                tonumber(c[12]), tonumber(c[13]), tonumber(c[14])} or nil, tr = c[15] ~= '' and c[15] or nil,
                lines = tonumber(c[5]) or 1, gtop = c[16] ~= '' and c[16] or nil, gbot = c[17] ~= '' and c[17] or nil}
            n = n + 1
        end
    end
    -- (2026-11-01 qa-fix-1101b: a sprite with several captions, the Ninja Pass buy panel's "解锁忍法帖奖励" over its
    -- "豪华版" badge, "豪华版 + 传说版": rows <sprite>#2, #3.. are its other captions, each a label of its own box
    -- (NarutoText2..), kept in e.more of the <sprite> row and out of M.capH; the <sprite> row may be zh "-", no caption)
    local parts = {}
    for k, e in pairs(M.tsp) do
        local b, i = match(k, '^(.*)#(%d+)$')
        if b and e.box then parts[#parts + 1] = {k, b, tonumber(i), e} end
    end
    for _, p in ipairs(parts) do
        M.tsp[p[1]] = nil
        local base = M.tsp[p[2]]
        if base then base.more = base.more or {}; base.more[p[3]] = p[4] end
    end
    -- (2026-10-31, user: the practice field's icon captions were all different sizes, each label shrank in its own
    -- caption box: Doi 31x19, Canh 35x21...; the captions of one atlas share one size, M.capH = the atlas's median
    -- caption height in image pixels)
    -- (qa-fix-1101k: only captions centred under their icon share the size; the arena's Back caption beside its arrow
    -- (PvpMainUI_1 xia_btn_fanhui, 34 px) took the median with the atlas's 12 px 暂未获得 tag and drew "Về" tiny)
    local hs = {}
    for k, e in pairs(M.tsp) do
        local b = e.box
        if b and b[5] and b[5] > 0 and b[4] and e.zh ~= '-' and math.abs(b[1] + b[3] / 2 - b[5] / 2) < b[5] * 0.15 then
            local a = match(k, '^(.*)/')
            hs[a] = hs[a] or {}
            hs[a][#hs[a] + 1] = b[4]
        end
    end
    M.capH = {}
    for a, l in pairs(hs) do table.sort(l); M.capH[a] = l[math.floor((#l + 1) / 2)] end
    return n
end
-- 2026-10-31 (loc-fixes-1031.md #2, PvP result screen): the sprite under a text sprite label is no longer disabled
-- (enabled = false) but drawn empty (Filled, fill 0), so the game's own enabled / alpha stay readable: the label
-- follows them (M.xtick). The result screen hides its header row (wenzi-wanjiamingzi / zaochengshanghai / huodejifen
-- over the name bars) and our labels stayed visible on it ("Tên nh…", "ST gây", "Điểm nhận" over DEFEAT).
-- (2026-10-31 regression: drawing every sprite empty left the lobby / Duel Arena captions as their English images
-- with our labels hidden; only the result screen's header row needs the game's own visibility, so only the atlases
-- in FILL are drawn empty, the others are disabled as before)
local FILL = {}
-- (d21 r105, 07/12) 神器 ArtifactItem.FullSprite (满级 icon-manji): the game shows it with UISprite.enabled = (level >= maxLevel),
-- so a disabled sprite cannot tell our hiding from the game's: every 神器 below max read "TỐI ĐA". Drawn empty instead.
FILL.ArtifactItem_1 = true
-- (2026-10-31: drawing empty did not hide the result screen headers either; those sprites are disabled like the rest
-- and their labels follow the sprite's alpha chain instead (the game fades the header row): MIRROR atlases only)
local MIRROR = {BattleFinalResult_1 = true}
-- (qa-fix-1101c) atlases of the big brush rank tier names (textSprite: sprite width, smaller letters)
local TIERFIT = {ArenaMainView_1 = true, ArenaRiseUpSharePanel_1 = true, PvpMainUI_1 = true}
-- (qa-fix-1101f) ninja cell corner tags laid out on one line (textSprite): atlas/sprite -> {len, top}
-- (qa-fix-1101g: keep = the sprite stays, the image pack's 登场 is a red ribbon without the glyphs: the label lies on its
-- body, len 0.8 of its height, wb 0.7 of its width, raised by dy of its height (the swallowtail below))
-- (qa-fix-1101k) vertical slot names laid across their slot (textSprite): atlas -> label width / height in sprite
-- heights, font size
M.SLOTFIT = {AccessoriesView_1 = {w = 1.28, h = 0.96, fs = 19}}
-- (18/11, user: the title screen's selected tab "Thành tựu" drew tiny: its sprite is 68 px in a ~200 px tab; these
-- tab words may run wider than their sprite, to this many times its width, before they shrink)
-- (user, same day: 2.1x on every tab was too big; only the selected 成就 tab, the narrowest sprite, grows, to about
-- the size of the selected "Vinh dự")
M.WIDEFIT = {['PlayerTitleView_1/yeqian-chengjiu01'] = 1.6}
M.ATLASFIT = {ChapterItemAtlas_Scroll = 1.0}
-- (round1119, user: the ban/pick "Đợi địch chọn" ran past the centre panel on both sides (and "Chọn ninja" over its
-- frame): the thick-outlined brush banners of the ban/pick atlases keep inside their own sprite, the letters shrink)
M.BANFIT = {DuoPVPAtlas1 = 0.86, WuDouMatchBattleAtlas = 0.86, ArenaMultiBattle_Atlas_3 = 0.86, CommonBanPick_Atlas_1 = 0.86,
    ExtremePVPMatchPickViewIconAtlas = 0.86, share_28_1 = 0.86, EasyPVPMatchPickAtlas = 0.86, KnockoutMatchBpView_1 = 0.86,
    KnockoutMatchBpView_2 = 0.86, AuditionMatchPickView_2 = 0.86, PVPAttrition3V3BpAtlas_2 = 0.86, SakuraMatchPickView_1 = 0.86,
    ExtremePVPMatchPickViewAtlas = 0.86}
-- (round1119, user: the battle top bar's 第②回 read "HỢP": the round number sits in the middle of the sprite, over the
-- word; the word lies left of the number, right-aligned to gap x the sprite's width left of its centre, w wide)
-- (the drawn ROUND / HIỆP images ran under the number too: the six PvP battle bars take this label, the sprite hidden;
-- the word may run past the sprite's left edge, over the bar)
M.SIDEFIT = {}
for _, a in ipairs({'ExtremePVPBattleUI_1', 'PVPMultiRTBattleUI_1', 'PVPRealTimeBattleUI_Assistant_1', 'PVPRealTimeBattleUI_OB_1',
    'PVPRealTimeBattleUI_1', 'PVPSingleAssistBattleUI_1'}) do M.SIDEFIT[a .. '/wenzi-dijihui'] = {gap = 0.17, w = 0.9} end
M.TAGFIT = {['NinjaIcon_1/recently'] = {len = 1.7, top = true}, ['NinjaItem_1/InGame'] = {len = 0.8, keep = true, wb = 0.7, dy = 0.075}}
-- 2026-11-02 (skip-btn-1102): a text sprite that is itself the button (its GameObject holds the collider: the movie /
-- plot 跳过 = AtlasDuihua/wenzi-tiaoguo) must stay enabled: NGUI's UICamera.Raycast drops a hit whose widget is not
-- visible (UIWidget.isVisible needs the widget enabled), so a disabled caption made the button dead. Those are drawn
-- empty (Filled, fill 0) instead, which leaves the widget visible to the raycast.
local function hitTarget(sp)
    local go = sp.gameObject
    for _, ty in ipairs({'Collider', 'Collider2D'}) do
        local ok, c = pcall(function() return go:GetComponent(typeof(UE[ty])) end)
        if ok and c ~= nil then return true end
    end
    return false
end
local function hide(sp, id)
    if M.tspHid[id] then return end
    local at = sp.atlas
    if at ~= nil and (FILL[at.name] or hitTarget(sp)) then
        -- (hidden the old way by an earlier load of this file: enabled again)
        if M.tspHid[id] == false then sp.enabled = true end
        local was = {sp.type, sp.fillAmount}
        -- (this NGUI's enum is UISprite.Type: UIBasicSprite.Type threw "invalid value for enum UISprite+Type", which
        -- aborted the whole layout, so FILL never worked; a failure now leaves the sprite drawn, the button alive)
        if pcall(function() sp.type = CS.UISprite.Type.Filled; sp.fillAmount = 0 end) then M.tspHid[id] = was
        else M.tspHid[id] = nil; pcall(function() sp.type = was[1]; sp.fillAmount = was[2] end) end
    else
        M.tspHid[id] = false
        sp.enabled = false
    end
end
local function unhide(sp, id)
    local h = M.tspHid[id]
    if h then sp.type = h[1]; sp.fillAmount = h[2] elseif h == false then sp.enabled = true end
    M.tspHid[id] = nil
end
-- 2026-10-31 (loc47, 1v1 result / OB result): BattleFinalResult_1's column captions (获得积分 / 造成伤害 over the values,
-- ObjTextInfo/container/Grid/*/SprN) are text sprites again, but the header row over the name bars
-- (ScoreGroup/ObjMove/Spr1..4: 玩家名字 / 最高连击 / 造成伤害 / 获得积分) is hidden by the game in a way neither enabled,
-- alpha nor the alpha chain shows (labels "Tên nh…", "ST gây", "Điểm nhận" stayed over DEFEAT): those keep the game's own
-- sprite (its own visibility; the image pack's picture if it ever shows).
local function gameOwned(sp, at)
    if at.name ~= 'BattleFinalResult_1' then return false end
    local p = sp.transform.parent
    local g = p and p.parent
    return p ~= nil and p.name == 'ObjMove' and g ~= nil and g.name == 'ScoreGroup'
end
local function dropParts(sp)
    for i = 2, 6 do
        local o = sp.transform:Find('NarutoText' .. i)
        if o then pcall(function() UE.Object.Destroy(o.gameObject) end) end
    end
end
-- (part, plab: one of the sprite's other captions (e.more, qa-fix-1101b) and its label NarutoText<n>)
-- (18/11, user: the title screen's red dot (Tabs/<tab>/RedPoint at 43,7) covered "Thành tựu": the longer word
-- runs under it; the dot moves to the tab's top right corner, clear of the word)
local function dotCorner(sp)
    local tab = sp.transform.parent and sp.transform.parent.parent
    local d = tab and tab:Find('RedPoint')
    if d then d.localPosition = UE.Vector3(72, 20, 0) end
end
local function textSprite(sp, part, plab)
    local id = K(sp)
    local lab = M.tspOf[id]
    -- (qa-fix-1101f: <persistentDataPath>/naruto-tsp-all.txt logs every sprite seen ("NarutoTspAll atlas/sprite wxh
    -- parent/name"), to find a text sprite that has no row yet)
    if M.tspAll and not part then pcall(function() UE.Debug.Log('NarutoTspAll ' .. tostring(sp.atlas and sp.atlas.name) .. '/' ..
        tostring(sp.spriteName) .. ' ' .. sp.width .. 'x' .. sp.height .. ' ' .. tostring(sp.transform.parent and sp.transform.parent.name) .. '/' .. sp.name) end) end
    local e
    if part then
        e, lab = part, plab
    elseif M.active then
        local at, name = sp.atlas, sp.spriteName
        if at ~= nil and name ~= nil then e = M.tsp[at.name .. '/' .. name] end
        if e and gameOwned(sp, at) then e = nil end
    end
    -- (the text sprite group's own wording first: 静音 on the mute icon is Mute, not the ninja Shizune)
    -- (then the short wording when there is one: sprite captions sit in tight boxes, 抗魔 = M.RES next to its value)
    local tr = e and (e.tr or shortOf(e.zh) or translate(e.zh))
    -- (2026-10-31 qa-fix-1031 #7: zh "-" = a sprite hidden with nothing in its place: 回 of the round banner 第 N 回,
    -- whose 第 sprite reads "Round" and the numeral sprite the digit)
    if e and e.zh == '-' then tr = ' ' end
    if not tr then -- not (or no longer) a text sprite: the sprite shows again
        if part then return end
        if lab then M.tspOf[id] = nil; M.tspSp[id] = nil; pcall(function() UE.Object.Destroy(lab.gameObject) end); unhide(sp, id); dropParts(sp) end
        return
    end
    if part then
        -- (a part is laid out with its sprite: no size / edge bookkeeping of its own)
    elseif lab == nil then
        -- (a label made by an earlier load of this file, after a pack update: reused, not doubled)
        local old = sp.transform:Find('NarutoText')
        lab = old and old:GetComponent(typeof(L))
        if lab then
            -- (an earlier version may have hidden the sprite another way: hide() below sets it again)
        else
            local go = UE.GameObject('NarutoText')
            go.layer = sp.gameObject.layer
            go.transform:SetParent(sp.transform, false)
            lab = go:AddComponent(typeof(L))
        end
        M.tspOf[id] = lab
    end
    local w, h = sp.width, sp.height
    if not part then
        M.tspSp[id] = sp
        M.tspSize[id] = w * 10000 + h -- (laid out again when the game sizes the sprite later: M.tspCheck)
    end
    local t = lab.transform
    lab.pivot = CS.UIWidget.Pivot.Center
    local bx = e.box
    if bx and bx[5] and bx[5] > 0 then
        -- an icon + caption sprite (iconcaptions.tsv): the icon stays (the image pack erased its caption), the label
        -- takes the caption's box (pixels from the image's top left, scaled to the widget)
        local kx, ky = w / bx[5], h / bx[6]
        t.localPosition = UE.Vector3((bx[1] + bx[3] / 2) * kx - sp.pivotOffset.x * w, (1 - sp.pivotOffset.y) * h - (bx[2] + bx[4] / 2) * ky, 0)
        w, h = bx[3] * kx, bx[4] * ky
    else
        -- (qa-fix-1101g: a TAGFIT keep tag stays drawn, the image pack has its ribbon without the glyphs)
        local tk = not part and sp.atlas ~= nil and M.TAGFIT[sp.atlas.name .. '/' .. tostring(sp.spriteName)]
        if tk and tk.keep then unhide(sp, id) else hide(sp, id) end
        -- the centre of the sprite's box, in its own space
        t.localPosition = UE.Vector3((0.5 - sp.pivotOffset.x) * w, (0.5 - sp.pivotOffset.y) * h, 0)
    end
    lab.depth = sp.depth + 1
    -- (2026-10-31, user: the turned "Phiêu Lưu" sign looked bad: a column of several words keeps upright, one word a
    -- line, like the stacked original; one long word still turns)
    -- (2026-10-31, user: columns turn like "Itachi", several words too (Ao Long Qua stacked one word a line looked
    -- wrong on the Itachi page); the lobby scroll that asked for stacking is an English image now)
    local stack = false
    if stack then tr = gsub(gsub(tr, '^%s+', ''), '%s+', '\n') end
    if e.vertical and not stack then t.localEulerAngles = UE.Vector3(0, 0, -90); w, h = h, w else t.localEulerAngles = UE.Vector3(0, 0, 0) end
    -- (the text may run 1.4x the sprite's width before it shrinks: captions keep one size, "Thiên phú" like "Ninja";
    -- 1.8x ran into the next caption where buttons sit close, the ninja screen's bottom row)
    -- (whole pixels: xLua refuses a fraction for an int property, the label then kept a 2 px height)
    -- (1.15x the sprite for a lone caption, the caption box itself for an icon: 1.4x ran into the neighbours, the ninja
    -- screen's bottom row and the profile's 抗魔 value)
    local lw = w * (bx and 1.05 or 1.15)
    local wf = not part and not bx and sp.atlas ~= nil and M.WIDEFIT[sp.atlas.name .. '/' .. tostring(sp.spriteName)]
    if not wf and not part and not bx and sp.atlas ~= nil and (e.opx or 0) >= 3 then -- (the pack caps opx at 3)
        wf = not e.vertical and h >= 60 and M.BANFIT[sp.atlas.name] or nil
        -- (low1119, user: the shrunk ban/pick banner sat high, against the countdown: lowered by an eighth of its box)
        if wf then local p = t.localPosition; t.localPosition = UE.Vector3(p.x, p.y - h * 0.12, 0) end
    end
    -- (scroll1119, user: the adventure chapter scrolls' names ("Làng Lá rực cháy") ran past the paper onto the wood: they
    -- keep the original glyphs' length, the longer names have short wordings in _tsp_short)
    if not wf and not part and not bx and sp.atlas ~= nil then wf = M.ATLASFIT[sp.atlas.name] end
    if wf then lw = w * wf end
    -- (an icon caption may run as wide as its icon: no shrinking of the longer words, Dat lai next to Doi)
    local capFs
    if bx and bx[5] and bx[5] > 0 then
        local ky = h / bx[4]
        -- (only a caption centred under its icon: one beside it, the lobby chat tabs, ran over the icon)
        -- (not a part: those are badges / titles of their own size, kept in their box)
        local centred = math.abs(bx[1] + bx[3] / 2 - bx[5] / 2) < bx[5] * 0.15
        -- (tag1124, user: the skin tags' words ("Truyền Thừa") ran past the ribbon's tip in the decoration hall: a tag
        -- (iconcaptions orientation "tag") keeps its words on the ribbon, its box)
        if not part and centred and not e.tag then lw = math.max(lw, bx[5] * (w / bx[3]) * 1.1) end
        -- (the words take the ribbon from the box's left edge to before the tip, 8 px of the image: "Truyền Thừa" was
        -- squeezed into the 42 px box of the 65 px 传承 tag)
        if not part and e.tag then
            local kx = w / bx[3]
            local tw = math.max(bx[3], bx[5] - bx[1] - 8)
            local p = t.localPosition
            t.localPosition = UE.Vector3(p.x + (tw - bx[3]) / 2 * kx, p.y, 0)
            lw = tw * kx
        end
        local mh = not part and centred and M.capH and sp.atlas and M.capH[sp.atlas.name]
        if mh then capFs = math.max(12, math.floor(mh * ky * 0.82)) end
        -- (tt1124, user: the tags' words were too small to read: letters 0.6 of the ribbon's height, the ribbon grows
        -- to their length, tagGrow below)
        if not part and e.tag then capFs = math.max(12, math.floor(sp.height * 0.72)) end
    end
    -- (2026-11-16 btn1116, user: the yellow / orange buttons with baked words ("Thử thách lại", "JOIN NOW") looked worse
    -- than the original in every language: the image pack has the button blank (iconcaptions.tsv orientation "button"),
    -- the label fills the button's text box, one line, the letters about the original's height)
    if e.btn and bx and bx[5] and bx[5] > 0 then
        lw = w
        capFs = math.max(12, math.floor(h * 1.0))  -- (btnfont1116, user: the label looked thin next to the chunky original)
        -- (btnfont1116c, user: the word sat high on the button: Latin letters fill the line's top, Chinese the whole
        -- line; lowered by a tenth of the box)
        local p = t.localPosition
        t.localPosition = UE.Vector3(p.x, p.y - h * 0.1, 0)
    end
    -- (2026-10-30: never past a clipping panel's edge: the Settings tabs grew under the tab list's clip and lost their
    -- last letters; the label is centred, so it keeps twice its distance to the nearer edge)
    pcall(function()
        local p, n = sp.panel, 0
        while p and n < 4 and not e.vertical do
            if p.hasClipping then
                local c = p.worldCorners
                local a, b = t:InverseTransformPoint(c[0]).x, t:InverseTransformPoint(c[2]).x
                local room = 2 * math.min(-math.min(a, b), math.max(a, b)) - 6
                if room > w * 0.8 then lw = math.min(lw, room) end
            end
            p, n = p.parentPanel, n + 1
        end
        -- (th2: nor past the screen's left edge: the leaderboard's selected tab "CP cá nhân" lost its "C")
        local lo = not e.vertical and M.scrLeft and M.scrLeft(sp, sp.transform)
        local x = t.localPosition.x
        if part then return end
        -- (laid out while its list slides in from the left, off screen: again each second, at most 10 times)
        local r = M.tspEdge[id]
        M.tspEdge[id] = nil
        if lo and x - lw / 2 < lo + 3 then
            if 2 * (x - lo - 3) > w * 0.6 then lw = 2 * (x - lo - 3)
            elseif (r and r[2] or 0) < 10 then M.tspEdge[id] = {sp, (r and r[2] or 0) + 1} end
        end
    end)
    -- (qa-fix-1101c: the big rank tier names (ranked page / rank-up share / PvP main, brush "见习一阶" over a diamond
    -- row) were English images; as labels the brush letters ran 1.15x wide and past the screen's right edge
    -- ("Tập Sự I" lost its "I"): the sprite's own width, letters about the original's height)
    local tierBig = not part and not bx and sp.atlas ~= nil and TIERFIT[sp.atlas.name] and h >= 60
    if tierBig then lw = math.min(lw, w) end
    lab.width, lab.height = math.max(math.floor(lw), 8), math.max(math.floor(h + 0.5), 8)
    lab.alignment = CS.NGUIText.Alignment.Center
    lab.overflowMethod = CS.UILabel.Overflow.ShrinkContent
    -- (2026-10-30: a one-line image keeps one line, except in a tall box (世界 / 组织 stacked): "Xuất trận" wrapped huge)
    lab.maxLineCount = (stack or e.lines > 1 or h > lw * 0.9) and 0 or 1
    lab.fontSize = capFs or math.max(12, math.min(80, math.floor(h * 0.78))) -- (a 234 px title drew 182 px letters)
    if stack then lab.fontSize = math.max(12, math.min(lab.fontSize, math.floor(lw / 3))) end
    -- (qa-fix-1101f) corner tags on ninja cells, two stacked characters in the original: one line, longer than the tag,
    -- laid from the tag's outer corner into the cell (len = the label's length / the tag's; the 更换 screen's 最近 ran
    -- "Gần / đây" over the 1/2/3 pick numbers; the ninja list's 登场 ribbon was a Chinese image)
    local tag = not part and not bx and sp.atlas ~= nil and M.TAGFIT[sp.atlas.name .. '/' .. tostring(sp.spriteName)]
    if tag then
        local p = t.localPosition
        lab.maxLineCount = 1
        lab.width = math.max(math.floor(w * tag.len), 8)
        if tag.top then
            -- (horizontal, along the tag's top edge, right edges kept)
            lab.height = math.max(math.floor(h * 0.5), 8)
            t.localPosition = UE.Vector3(p.x - (lab.width - w) / 2, p.y + h * 0.36, 0)
        elseif tag.keep then
            -- (qa-fix-1101g: on the ribbon itself, inside its band (wb of the tag's width), raised by dy of its height)
            lab.height = math.max(math.floor(h * (tag.wb or 0.7)), 8)
            t.localPosition = UE.Vector3(p.x, p.y + w * (tag.dy or 0), 0)
        else
            -- (turned: the text runs down the cell's side from the tag's top)
            t.localPosition = UE.Vector3(p.x, p.y - (lab.width - w) / 2, 0)
        end
        lab.fontSize = math.max(12, math.floor(lab.height * 0.8))
    end
    if tierBig then lab.fontSize = math.floor(h * 0.52) end
    local side = not part and not bx and sp.atlas ~= nil and M.SIDEFIT[sp.atlas.name .. '/' .. tostring(sp.spriteName)]
    if side then
        local p = t.localPosition
        lab.maxLineCount = 1
        lab.width = math.max(math.floor(w * side.w), 8)
        lab.pivot = CS.UIWidget.Pivot.Right
        lab.alignment = CS.NGUIText.Alignment.Right
        t.localPosition = UE.Vector3(p.x - w * side.gap, p.y, 0)
    end
    -- (rv1116, user: the lobby mic tabs' "Thế / giới" / "Tổ / chức" (ChatSubtitle icon-world / -wto / -team, two stacked
    -- characters beside the mic) were tiny: two lines, as tall as the icon, grown into the free room on their right)
    if not part and bx and sp.atlas ~= nil and find(sp.atlas.name, '^ChatSubtitle') and find(tostring(sp.spriteName), '^icon%-') then
        local p, nw = t.localPosition, math.floor(w * 1.5)
        lab.width, lab.height = nw, math.floor(math.max(h, sp.height * 0.9))
        t.localPosition = UE.Vector3(p.x + (nw - w) / 2 - w * 0.08, p.y, 0)
        lab.maxLineCount = 2
        lab.fontSize = math.max(12, math.floor(lab.height * 0.48))
        tr = gsub(gsub(tr, '^%s+', ''), '%s+', '\n', 1) -- (one word a line, like the stacked original)
    end
    -- (qa-fix-1101k: the accessory slots' engraved names (AccessoriesView_1 zi-*, a 26x50 column in a 100x100 slot) were
    -- a turned line of 16-20 px, tiny in every language: they lie across the slot now, up to 2 lines)
    local slot = not part and not bx and e.vertical and sp.atlas ~= nil and M.SLOTFIT[sp.atlas.name]
    if slot and find(tostring(sp.spriteName), '^zi%-') then
        t.localEulerAngles = UE.Vector3(0, 0, 0)
        lab.width, lab.height = math.floor(sp.height * slot.w), math.floor(sp.height * slot.h)
        lab.maxLineCount = 2
        lab.fontSize = slot.fs
    end
    -- (lang1130, sheet r080: the 超影特权 board's brush "สิทธิ์ซูเปอร์คาเงะ" ran past its white panel at both ends: the
    -- panel's inner length is a bit over half the sprite's text box)
    local banzi = not part and sp.atlas ~= nil and sp.atlas.name == 'ChaoYinPrivilegeShopNewAtlas' and tostring(sp.spriteName) == 'banzi-1'
    if banzi then
        lab.width = math.floor(lab.width * 0.56)
        lab.fontSize = math.min(lab.fontSize, 48)
    end
    -- (lang1130, sheet r093: the mission hall's task grade tags (UINinjaTaskMainView_1 wenzi-S/A/B/C, "A级任务" down a
    -- 40x92 tag) ran "ภารกิจระดับ A" past the tag into the next rows: the tag's own length)
    if not part and sp.atlas ~= nil and sp.atlas.name == 'UINinjaTaskMainView_1' and find(tostring(sp.spriteName), '^wenzi%-') then
        lab.width = math.min(lab.width, math.floor(math.max(sp.width, sp.height) * 0.95))
        lab.maxLineCount = 1
    end
    -- (2026-10-31, user: "Xuất trận" / "Phiêu Lưu" looked nothing like the brush originals: large calligraphy sprites,
    -- those with a gradient or 40 px and taller, take the pack's brush face and the image's gradient)
    local big = e.gtop or h >= 40 or stack
    local f = big and packFont('brush') or packFont('title')
    if f then lab.trueTypeFont = f end
    -- (and the Thai brush face drew it as a dark tangle: the title face there)
    if banzi and M.code == 'th' then local tf = packFont('title'); if tf then lab.trueTypeFont = tf end end
    lab.color = colour(e.fill) or UE.Color.white
    local gt, gb = colour(e.gtop), colour(e.gbot)
    pcall(function()
        lab.applyGradient = gt ~= nil and gb ~= nil
        if gt and gb then lab.color = UE.Color.white; lab.gradientTop = gt; lab.gradientBottom = gb end
    end)
    -- (2026-10-30: the sprite's own alpha: a faint watermark word stays faint, the vault file page's 能力)
    lab.alpha = sp.alpha
    if not M.tspOn(sp) then lab.enabled = false end -- (lang1130)
    M.ticking = true; lab.text = tr; M.ticking = false
    if not part and sp.atlas ~= nil and sp.atlas.name == 'PlayerTitleView_1' and find(tostring(sp.spriteName), '^yeqian%-') then pcall(dotCorner, sp) end
    if M.trace then UE.Debug.Log(format('NarutoTsp %s a=' .. tostring(sp.alpha) .. ' c=' .. tostring(sp.color) .. ' %s w=%.1f h=%.1f sp=%dx%d lab=%dx%d fs=%d box=%s', tr, sp.spriteName, w, h, sp.width, sp.height, lab.width, lab.height, lab.fontSize, tostring(bx and bx[4]))) end
    local oc = colour(e.outline)
    -- (iosblur1210, user on iPhone: the 许愿牌 word tiles "Chiến lực vượt trời cao!" were hard to read) an outline in
    -- the text's own colour only fattens the strokes and fills the counters of a, e, o: none
    if oc and not (gt and gb) then
        local fc = lab.color
        if math.abs(oc.r - fc.r) + math.abs(oc.g - fc.g) + math.abs(oc.b - fc.b) < 0.15 then oc = nil end
    end
    local ok, err = pcall(function()
        -- (this NGUI has Shadow / Outline / InterativeOutline / Blur, no Outline8)
        if oc then lab.effectStyle = CS.UILabel.Effect.Outline else lab.effectStyle = CS.UILabel.Effect.None end
        -- (the outline grows with the text, about 1 px per 16 px of font: the measured 3 px made small captions blotchy,
        -- user on the profile tabs; NGUI's Outline repeats the glyphs at that distance)
        local od = e.btn and 2 or math.min(e.opx, math.max(1, math.floor(lab.fontSize / 16)))
        if oc then lab.effectColor = oc; lab.effectDistance = UE.Vector2(od, od) end
    end)
    if not ok then warn('text sprite effect', err) end
    if not part and e.tag then
        local okg, eg = pcall(M.tagGrow, sp, id, lab, tr)
        if not okg then warn('tag grow', eg) end
    end
    -- (qa-fix-1101b: the sprite's other captions, each its own label NarutoText<n>)
    if not part and e.more then
        for i, e2 in pairs(e.more) do
            local nm = 'NarutoText' .. i
            local o = sp.transform:Find(nm)
            local l2 = o and o:GetComponent(typeof(L))
            if not l2 then
                local go = UE.GameObject(nm)
                go.layer = sp.gameObject.layer
                go.transform:SetParent(sp.transform, false)
                l2 = go:AddComponent(typeof(L))
            end
            local ok2, err2 = pcall(textSprite, sp, e2, l2)
            if not ok2 then warn('text sprite part', err2) end
        end
    elseif not part and sp.transform.childCount > 1 then
        dropParts(sp)
    end
end
-- 2026-10-31 (qa-fix-1031 #12): the normal recruit free button is three pieces, "免费" + digit sprites + "抽"
-- (KHSwitch/state1: SpriteZi1, Num/Num1.., SpriteZi2), and read word by word ("Free 30 Rút"). They are read as one text,
-- translate('免费30抽') ("30 lượt miễn phí"), shown by SpriteZi1's label over the whole row; the digits and SpriteZi2's
-- label are hidden. Run after each layout of those sprites and each digit change.
local SPT = typeof(S)
local function freeRow(st)
    if st == nil or st.name ~= 'state1' or st.parent == nil or st.parent.name ~= 'KHSwitch' then return end
    local z1, z2, num = st:Find('SpriteZi1'), st:Find('SpriteZi2'), st:Find('Num')
    if not (z1 and z2 and num) then return end
    local s1, s2 = z1:GetComponent(SPT), z2:GetComponent(SPT)
    local l1, l2 = s1 and M.tspOf[K(s1)], s2 and M.tspOf[K(s2)]
    if not (l1 and l2) then return end
    local ds = {}
    for i = 0, num.childCount - 1 do
        local c = num:GetChild(i)
        local d = c.gameObject.activeSelf and c:GetComponent(SPT)
        local v = d and match(d.spriteName or '', '^num_(%d)$')
        if v then ds[#ds + 1] = {c.position.x, v, d} end
    end
    if #ds == 0 then return end
    table.sort(ds, function(a, b) return a[1] < b[1] end)
    local n = ''
    for _, d in ipairs(ds) do n = n .. d[2] end
    local tr = translate('免费' .. n .. '抽')
    if not tr or find(tr, '抽') then return end
    for _, d in ipairs(ds) do if d[3].enabled then d[3].enabled = false end end
    -- the row from SpriteZi1's left edge to SpriteZi2's right edge, in SpriteZi1's space (l1's parent)
    local a = z1:InverseTransformPoint(s1.worldCorners[0])
    local b = z1:InverseTransformPoint(s2.worldCorners[2])
    local w = math.abs(b.x - a.x) * 1.15
    l1.transform.localPosition = UE.Vector3((a.x + b.x) / 2, (0.5 - s1.pivotOffset.y) * s1.height, 0)
    l1.width = math.max(math.floor(w), 8)
    M.ticking = true
    if l1.text ~= tr then l1.text = tr end
    if l2.text ~= '' then l2.text = '' end
    M.ticking = false
end
-- (canh1207c, 08/12 user: some scene names still small) the practice scene picker's names (PracticeChangeSceneAtlas
-- title_*): the Chinese fits a narrow sprite (十周年 62 px), the drawn names do not. Their widget is widened to the room it
-- needs (TTL_BOX), left edge kept; the image pack has each name fitted to that box and packed at the sprite's own
-- size, so the widened widget stretches it back to the drawn shape. zh (M.active false) keeps the sprites as they are.
local TTL_BOX = { -- sprite px: room each drawn name needs (widest language, squeezed to 0.8 at most, <= 1.7x)
    title_caidengloutai = 119, title_canyuanhuichang = 134, title_chongjianjiedao = 135, title_chuntiantingyuan = 140, title_daheitian = 93,
    title_dianmozhijian = 140, title_dibaotianxing = 137, title_gongyuankongdi = 140, title_haiyuanmijing = 140, title_hunianchunjie = 135,
    title_liyushiqiao = 140, title_longniandaji = 140, title_maniandaji = 140, title_muyecangming = 140, title_muyecunkongdi = 121,
    title_nanguaxiaojing = 140, title_qiujishenshe = 140, title_renzhejuedouchang = 125, title_renzheshaonv = 99, title_renzhexuexiao = 108,
    title_shengdanjishi = 140, title_sheniandaji = 121, title_shizhounian = 88, title_shujiejianglin = 140, title_tiankongyaosai = 140,
    title_tiantaiwuguan = 140, title_wenquanjie = 130, title_xiaridouji = 140, title_yinghuajiedao = 118, title_youyuekongting = 140,
    title_yuebaoxinghe = 136, title_yunleixia = 108,
}
M.ttlSp = {}
local TTL_H = 29 -- sprite px: the lower names (25 / 27) are raised to the common height
M.ttlK = M.ttlK or {}
local function titleWide(sp)
    if not M.active then return end
    local at = sp.atlas
    if at == nil or at.name ~= 'PracticeChangeSceneAtlas' then return end
    local nm = sp.spriteName
    if nm == nil or not find(nm, '^title_') then return end
    if not M.ttlTick then M.ttlSp[sp] = true; M.ttlUntil = UE.Time.unscaledTime + 1.5 end
    local d = sp:GetAtlasSprite()
    local box = TTL_BOX[nm]
    if box == nil or d == nil or d.width <= 0 or d.height <= 0 then return end
    local hb = math.max(d.height, TTL_H)
    box = math.max(d.width, box) * hb / d.height
    -- widget units per sprite px, read while the game's own size is on the widget
    local rec = M.ttlK[sp]
    local k
    if rec ~= nil and rec.n == nm and sp.width == rec.w and sp.height == rec.h then return end
    if rec ~= nil and rec.n == nm and sp.height == rec.h then k = rec.k else k = sp.height / d.height end
    local ww, wh = math.floor(box * k + 0.5), math.floor(hb * k + 0.5)
    local cw, ch = sp.width, sp.height
    M.ttlK[sp] = {n = nm, w = ww, h = wh, k = k}
    if cw == ww and ch == wh then return end
    local t = sp.transform
    local p = t.localPosition
    sp.width, sp.height = ww, wh
    -- left edge and vertical middle kept
    t.localPosition = UE.Vector3(p.x + (ww - cw) * sp.pivotOffset.x, p.y + (wh - ch) * (sp.pivotOffset.y - 0.5), p.z)
    if M.trace then UE.Debug.Log(format('NarutoLang canh %s %dx%d->%dx%d', nm, cw, ch, ww, wh)) end
end
M.textSprite = function(sp)
    pcall(titleWide, sp)
    textSprite(sp)
    local p = sp.transform.parent
    if p and (p.name == 'state1' or p.name == 'Num') then
        local ok, e = pcall(freeRow, p.name == 'Num' and p.parent or p)
        if not ok then warn('free row', e) end
    end
end
-- 2026-10-30: a sprite can be sized after OnInit (the login icons start 2 px high, the label shrank to dots) or get its
-- atlas without a spriteName call (the mute icon had no label): every few seconds the visible sprites of the table are
-- checked and laid out again when new or resized.
M.tspSize = {}
-- (lang1130, sheet r093) the mission hall's grade tags (wenzi-*, disabled in the prefab) on a column that has its
-- own TaskNameLabel draw no text: the game switches the tag on for graded tasks and the two words were drawn over
-- each other (the sprite's enabled flag is no guide: this layer hides a text sprite by disabling it)
function M.tspOn(sp)
    return not (find(tostring(sp.spriteName), '^wenzi%-') and sp.transform:Find('TaskNameLabel') ~= nil)
end
function M.tspCheck()
    if not M.active or next(M.tsp) == nil then return end
    local ss = UE.Object.FindObjectsOfType(typeof(CS.UISprite))
    for i = 0, ss.Length - 1 do
        local sp = ss[i]
        local at, name = sp.atlas, sp.spriteName
        if at ~= nil and at.name == 'PracticeChangeSceneAtlas' then M.ttlTick = true; pcall(titleWide, sp); M.ttlTick = false end -- (canh1207c) the game resizes it again
        if at ~= nil and name ~= nil and M.tsp[at.name .. '/' .. name] then
            local id = K(sp)
            if M.tspOf[id] == nil or M.tspSize[id] ~= sp.width * 10000 + sp.height then pcall(M.textSprite, sp) end
            local lab = M.tspOf[id]
            if lab ~= nil and not M.tspOn(sp) then pcall(function() if lab.enabled then lab.enabled = false end end) end
        end
    end
end
local function rawSpriteInit(sp) sp:OnInit() end
local function onSpriteInit(args)
    local sp = args[0]
    local t0 = M.pnow and M.pnow()
    S._OnInit_x = nil
    local ok, e = pcall(rawSpriteInit, sp)
    S._OnInit_x = hooks.sinit
    if M.active and next(M.tsp) ~= nil then local ok2, e2 = pcall(M.textSprite, sp); if not ok2 then warn('text sprite', e2) end end
    if t0 then M.pt('spriteInit', t0) end
    if not ok then error(e, 0) end
end
local function onSpriteName(args)
    local sp, v = args[0], args[1]
    local t0 = M.pnow and M.pnow()
    S._set_spriteName_1x234 = nil
    local ok, e = pcall(function() sp.spriteName = v end)
    S._set_spriteName_1x234 = hooks.sname
    if (M.tspOf[K(sp)] ~= nil or M.active and next(M.tsp) ~= nil) then pcall(M.textSprite, sp) end
    if t0 then M.pt('spriteName', t0) end
    if not ok then error(e, 0) end
end
function M.installSprites()
    if M.spriteHooked then return end
    M.spriteHooked = true
    local ok, e = pcall(function()
        xlua.private_accessible(S)
        hooks.sinit = CS.ILRuntime.ILBridge(onSpriteInit)
        S._OnInit_x = hooks.sinit
        hooks.sname = CS.ILRuntime.ILBridge(onSpriteName)
        S._set_spriteName_1x234 = hooks.sname
    end)
    if not ok then warn('hook sprite', e) end
end
-- 2026-10-30 (user): the lobby building signs (SpriteRenderers Building.*/tip/bg/name, not NGUI) are text too: the
-- sign sprite is hidden and a TextMesh (pack font, white on a dark outline, read top to bottom, fitted to the sign)
-- shows the short wording of its Chinese (English in capitals, as the original calligraphy fills the sign).
M.SIGNS = {['wenzi-zhu-paihangbang'] = '排行榜', ['wenzi-zuzhi'] = '组织', ['wenzi-juedouchang'] = '决斗场',
    ['wenzi-fengraozhijian'] = '丰饶之间', renzhetiaozhan = '忍者挑战', ['wenzi-shilianchang'] = '试炼之地',
    ['wenzi-renwujihuisuo'] = '任务集会所', ['wenzi-xiaoduituxi'] = '小队突袭', ['wenzi-zhanqusaishi'] = '战区赛事',
    ['wenzi-renzedasai'] = '忍者大赛', ['weniz-wudouji'] = '武斗祭', ['wenzi-jibanduizhan'] = '羁绊对战', ['wenzi-renhuaju'] = '忍话剧'}
-- d8-M row 265: pack reloads reset the layout pass, but Unity keeps the old text children.
-- Keep the source sprite too: our replacement hides it, so a reload must still find the sign.
M.signSource = M.signSource or {}
M.signDone = {} -- renderer instance id -> true for this pack load
local function clearSignText(r)
    for i = r.transform.childCount - 1, 0, -1 do
        local t = r.transform:GetChild(i)
        if t.name == 'NarutoSign' then
            t.gameObject:SetActive(false) -- Destroy is deferred until the end of the frame.
            UE.Object.Destroy(t.gameObject)
        end
    end
end
local function signMesh(r, f, text, color, order, dx, dy)
    local go = UE.GameObject('NarutoSign')
    go.layer = r.gameObject.layer
    local t = go.transform
    t:SetParent(r.transform, false)
    -- (the white text a hair nearer the camera than its black outline: same sorting order as the sign, so UI windows
    -- over the lobby cover them like they cover the sign)
    t.localPosition = UE.Vector3(dx, dy, order > 2 and -0.01 or 0)
    local tm = go:AddComponent(typeof(UE.TextMesh))
    tm.font, tm.fontSize, tm.anchor, tm.alignment = f, 64, UE.TextAnchor.MiddleCenter, UE.TextAlignment.Center
    tm.text, tm.color, tm.characterSize = text, color, 0.1
    local mr = go:GetComponent(typeof(UE.MeshRenderer))
    -- drawn in the sign's own queue / order (UI windows over the lobby cover it as they cover the sign)
    if M.signMat == nil or M.signFont ~= f then
        if M.signMat ~= nil then UE.Object.Destroy(M.signMat) end
        M.signMat, M.signFont = UE.Material(f.material), f
    end
    pcall(function() M.signMat.renderQueue = r.sharedMaterial.renderQueue end)
    mr.sharedMaterial = M.signMat
    mr.sortingLayerID, mr.sortingOrder = r.sortingLayerID, r.sortingOrder
    return tm, mr
end
function M.signs()
    if not M.active then return end
    local okc, ec = pcall(M.tspCheck); if not okc then warn('tsp check', ec) end
    local f = packFont('title')
    if f == nil then return end
    -- Do not retain source sprites from scenes that Unity has already destroyed.
    for id, source in pairs(M.signSource) do
        local ok, go = pcall(function() return source.renderer.gameObject end)
        if not ok or go == nil then M.signSource[id] = nil end
    end
    local rs = UE.Object.FindObjectsOfType(typeof(UE.SpriteRenderer))
    for i = 0, rs.Length - 1 do
        local r = rs[i]
        local id = r:GetInstanceID()
        -- xLua can return another wrapper for the same renderer; use its stable instance id.
        local source = M.signSource[id]
        local sp = r.sprite or (source and source.renderer == r and source.sprite)
        local zh = sp and M.SIGNS[sp.name]
        -- (2026-10-30: other scenes' signs, iconcaptions.tsv rows with atlas "scene": the image pack erased their text,
        -- the sprite stays and the text goes in its box)
        local e = sp and not zh and M.tsp['scene/' .. sp.name]
        if e then zh = e.zh end
        if zh and M.signDone[id] then if not e then r.sprite = nil end -- (the game put the sign back)
        elseif zh then
            -- (the full wording when it has at most 10 letters, "Xếp Hạng"; else the short one, "Phong Nhiêu")
            local tr = translate(zh)
            if tr == nil or select(2, gsub(tr, CHAR, '')) > 10 then tr = shortOf(zh) or tr end
            if tr then
                clearSignText(r)
                M.signSource[id] = {renderer = r, sprite = sp}
                if not find(tr, '[\128-\255]') then tr = string.upper(tr) end
                local c, along, across, vertical, top
                local bx = e and e.box
                if bx and bx[6] then
                    -- the box in the image's pixels from its top left, in the sprite's units around its pivot
                    local ppu, pv = sp.pixelsPerUnit, sp.pivot
                    c = UE.Vector3((bx[1] + bx[3] / 2 - pv.x) / ppu, (bx[6] - bx[2] - bx[4] / 2 - pv.y) / ppu, 0)
                    along, across, vertical = math.max(bx[3], bx[4]) / ppu, math.min(bx[3], bx[4]) / ppu, bx[4] > bx[3]
                else
                    -- fitted in the sprite's own space along its long side, centred on the sign's backdrop (tip/bg, the
                    -- parent sprite), not on the name sprite's pivot (user: the text sat low on the sign)
                    local b = sp.bounds.size
                    along, across, vertical = math.max(b.x, b.y), math.min(b.x, b.y), b.y > b.x
                    c = sp.bounds.center
                    local pr = r.transform.parent and r.transform.parent:GetComponent(typeof(UE.SpriteRenderer))
                    if pr and pr.sprite then
                        local pb = pr.sprite.bounds
                        c = r.transform:InverseTransformPoint(pr.transform:TransformPoint(pb.center))
                        top = r.transform:InverseTransformPoint(pr.transform:TransformPoint(pb.center + UE.Vector3(0, pb.extents.y, 0))).y
                    end
                end
                -- (2026-10-30: Japanese / Korean columns stack their characters upright, as the Chinese does)
                local stack = vertical and (M.loaded == 'ja' or M.loaded == 'ko')
                if stack then
                    local cs_ = {}
                    for ch in gsub(tr, '%s', ''):gmatch(CHAR) do cs_[#cs_ + 1] = ch end
                    tr = table.concat(cs_, '\n')
                end
                local fill = e and colour(e.fill) or UE.Color.white
                local line = e and colour(e.outline) or (not e and UE.Color.black)
                local tm, mr = signMesh(r, f, tr, fill, 3, c.x, c.y)
                local sx = math.max(math.abs(r.transform.lossyScale.x), 1e-6)
                local len, thick = mr.bounds.size.x / sx, mr.bounds.size.y / sx
                if stack then len, thick = thick, len end
                -- (the build has no TextMesh.characterSize getter: the size is kept here)
                local cs = 0.1 * math.min(along * 0.95 / math.max(len, 1e-6), across * 0.95 / math.max(thick, 1e-6))
                local rot = UE.Vector3(0, 0, vertical and not stack and -90 or 0)
                -- a lobby column starts under the backdrop's rounded top, as the calligraphy does (the backdrop fades
                -- out downwards, so its centre sits low)
                if top and vertical then
                    c = UE.Vector3(c.x, top - across * 0.35 - len * cs / 0.1 / 2, c.z)
                    tm.transform.localPosition = UE.Vector3(c.x, c.y, -0.01)
                end
                tm.characterSize = cs
                tm.transform.localEulerAngles = rot
                if line then
                    local d = across * 0.035
                    for _, o in ipairs({{d, 0}, {-d, 0}, {0, d}, {0, -d}, {d, d}, {-d, -d}, {d, -d}, {-d, d}}) do
                        local m = signMesh(r, f, tr, line, 2, c.x + o[1], c.y + o[2])
                        m.characterSize = cs
                        m.transform.localEulerAngles = rot
                    end
                end
                if not e then r.sprite = nil end
                M.signDone[id] = true
            end
        end
    end
end

-- 2026-10-31 (backend/work/loc-fixes-1031.md): per-label rules around the main layout (M.adj, called by accept() in
-- local-lang.lua instead of adjust()) and a watcher (M.xtick, from M.tick) for what the game places after the text.
local adjust0, ems = ctx.adjust, ctx.ems
M.watch, M.fs0, M.cmov = M.watch or {}, M.fs0 or {}, M.cmov or {}
-- (#6) larger than the game's size: Latin letters at a small Chinese size read much smaller (broadcast tip, 16 px)
M.FS = {['优先消耗道具，道具不足时可消耗点券发送'] = 1.25}
-- (#3) a centred caption with an icon in front of it keeps its left edge and grows to the right (friend-duel room
-- mode switch "[u]决斗场模式": the swap icon, 1 px over the Chinese, covered the "C" of "Chế độ Đấu Trường")
M.LEFTKEEP = {ChoseLevel = true, ['LevelNinjaBtn/Container/ChoseLevel'] = true}
-- (#3) a label that must start after the label it overlaps at its start (friend-duel room: the grey "(战力带入同巅峰对决
-- 决赛)" was drawn over "战力带入" = "Tính LC")
M.AFTER = {['(战力带入同巅峰对决决赛)'] = true, ['（战力带入同巅峰对决决赛）'] = true}
-- 2026-10-31 (backend/work/loc-layout-1031b.md): labels too narrow for any natural wording scrolled (fit()'s marquee).
-- Each rule below is scoped by its name and parents (a broad change once broke other screens) and picks the best of:
-- grow into the free space beside it, two lines where the box is tall enough, or shrink, never below 0.85 of the size.
-- pre(label, zh, tr) runs before the main layout (a text to show instead, or nil); post(label, zh, out, tr) after it (the
-- text to show, or nil to keep out). The home state (place, pivot, box) is put back before each layout, so a rule never
-- builds on its own earlier change.
local PV, OV = CS.UIWidget.Pivot, CS.UILabel.Overflow
local MIN = 0.85
local SPR = typeof(CS.UISprite)
local function fkey(label)
    local f = label.trueTypeFont
    return f ~= nil and match(f.name, '^NarutoFont%-(%a+)$') or 'game'
end
-- the px the text needs at the label's size (0.1 em margin, as fit())
local function need(label, s) return (ems(s, fkey(label)) + 0.1) * label.fontSize end
M.need = need -- (tt1124: the text sprite tags, laid out above this line)
-- (tt1124, user: the decoration hall's tags (iconcaptions "tag", a 65x30 ribbon, two Chinese characters) were hard to
-- read, "Truyền Thừa" shrunk to a few px: the ribbon (blank in the image pack) grows to its words at their full size,
-- at most 2.4x, its left edge kept; textSprite lays it out again when tspCheck sees the new width. M.tagW0[id] keeps the
-- sprite's own width, so a recycled cell with a shorter word gets it back.)
M.tagW0 = M.tagW0 or {}
function M.tagGrow(sp, id, lab, tr)
    local g = M.tagW0[id]
    if g == nil or (sp.width ~= g.w and sp.width ~= g.set) then
        g = {w = sp.width, p = sp.transform.localPosition}
        M.tagW0[id] = g
    end
    local room = lab.width * g.w / sp.width
    local W = g.w
    local n = need(lab, tr)
    if n > room then W = math.min(math.floor(g.w * (n + 6) / room + 0.5), math.floor(g.w * 2.8)) end
    if W == sp.width then return end
    g.set = W
    sp.width = W
    local px = sp.pivotOffset.x
    if px > 0 then
        local p = g.p
        sp.transform.localPosition = UE.Vector3(p.x + (W - g.w) * px, p.y, p.z)
    end
end
M.home = M.home or {} -- instance id -> {localPosition, rawPivot, width, height, maxLineCount, alignment}
local function home(w)
    local id = K(w)
    local h = M.home[id]
    if h == nil then
        h = {w.transform.localPosition, w.rawPivot, w.width, w.height}
        pcall(function() h[5] = w.maxLineCount; h[6] = w.alignment end)
        M.home[id] = h
    end
    return h
end
M.hpos = M.hpos or {} -- instance id -> a moved transform's own localPosition
local function hpos(t)
    local id = t:GetInstanceID()
    local h = M.hpos[id]
    if h == nil then h = t.localPosition; M.hpos[id] = h end
    return h
end
local function restore(w)
    local h = M.home[K(w)]
    if h == nil then return end
    w.rawPivot = h[2]; w.transform.localPosition = h[1]
    if h[5] ~= nil then w.maxLineCount = h[5]; w.alignment = h[6] end
    w.height = h[4]
end
-- the label shows its whole text (no scrolling) in a fixed box of width w
local function whole(label, w, pivot, x, y, lines)
    M.marquee[K(label)] = nil
    if pivot then label.rawPivot = pivot end
    if x then local lp = label.transform.localPosition; label.transform.localPosition = UE.Vector3(x, y or lp.y, lp.z) end
    label.overflowMethod = OV.ShrinkContent
    label.width = math.max(math.floor(w), 8)
    pcall(function() label.maxLineCount = lines or 1 end)
end
local function child(t, pat)
    for i = 0, t.childCount - 1 do local c = t:GetChild(i); if find(c.name, pat) then return c end end
end
-- the x span of a widget in the space of transform `p`
local function spanIn(p, w)
    local c = w.worldCorners
    local a, b = p:InverseTransformPoint(c[0]).x, p:InverseTransformPoint(c[2]).x
    return math.min(a, b), math.max(a, b)
end
-- the clipping scroll view's x span around the label, in its parent's space (nil: none)
local function clipIn(label)
    local p, n = label.panel, 0
    while p and n < 4 do
        if p.hasClipping then
            local c = p.worldCorners
            local par = label.transform.parent
            local a, b = par:InverseTransformPoint(c[0]).x, par:InverseTransformPoint(c[2]).x
            return math.min(a, b), math.max(a, b)
        end
        p, n = p.parentPanel, n + 1
    end
end
local FIX = {}
-- (1) the cosmetic's special parts (动作 / 造型 / 立绘 / 奥义) on the skin detail popups, recommended skin page and act 1038
-- (SpecialParts/SpecialPart (n)/SpecialLabl[2], ResizeFreely 36 px, left edge at the middle of its 58 px tag sprite): the
-- text is centred on its own tag sprite and may take the tag's width less 3 px a side ("Động tác" scrolled in 39 px).
FIX.part = {post = function(label, zh, out, tr)
    local t = label.transform
    local sp = child(t.parent, '^SpecialSprite')
    sp = sp and sp:GetComponent(SPR)
    if sp == nil then return nil end
    -- 2026-11-10 (user, Sảnh Trang Trí "chữ Tranh bị chạy"): on the AvatarHall bar (AvatarSpecialPartsComp) the tag
    -- sprite is anchored to the label and follows its width, so "sprite less 6 px" grew the label 16 px on every skin
    -- picked. There the label keeps its own box (restored above) and only widens to its text; the tag wraps it.
    local a, b = sp.leftAnchor, sp.rightAnchor
    if (a ~= nil and a.target == t) or (b ~= nil and b.target == t) then
        local h = home(label)
        local w = math.max(h[3], math.ceil(need(label, out)))
        if label.width ~= w then label.width = w end
        return out
    end
    local W = sp.width - 6
    -- (2026-10-31 loc46: the short wording when the full one does not fit the tag: 立绘 "Hình nhân vật" -> "Hình vẽ")
    if need(label, out) * MIN > W then
        local s = shortOf(zh)
        if s == nil or find(s, '%[') or need(label, s) * MIN > W then return nil end
        out = s
    end
    local q = sp.transform.localPosition
    local h = home(label)
    local cx = q.x + (0.5 - sp.pivotOffset.x) * sp.width
    local y = h[1].y + (0.5 - label.pivotOffset.y) * label.height
    whole(label, W, PV.Center, cx, y)
    label.alignment = CS.NGUIText.Alignment.Center
    return out
end}
-- (2) the mail list's "临期！" badge text (ClickContainer/Overdue/NewLb_9, centred on the badge at the item's right edge,
-- clipped by the list): keeps its right edge (inside the clip) and grows left up to the title bar (SpriteTextBG).
FIX.overdue = {post = function(label, zh, out, tr)
    local t = label.transform
    local item = t.parent.parent
    local h = home(label)
    local fs = label.fontSize
    local right = h[1].x + (1 - label.pivotOffset.x) * h[3]
    local lo, hi = clipIn(label)
    if hi then right = math.min(right, hi - 3) end
    local left = right - fs * 6
    local bg = child(item, '^SpriteTextBG$')
    bg = bg and bg.gameObject.activeSelf and bg:GetComponent(typeof(CS.UIWidget))
    if bg then local _, b2 = spanIn(t.parent, bg); left = math.max(left, b2 + 4) end
    local n = need(label, out)
    if n * MIN > right - left then return nil end
    whole(label, math.min(right - left, math.ceil(n)), PV.Right, right, h[1].y + (0.5 - label.pivotOffset.y) * label.height)
    return out
end}
-- (3) the PvP main screen's honour link "[u]荣耀" (NinjaSpiritInfoItem/Info/btnVip (1)/container/VipLevel, a 50 px
-- ShrinkContent box beside its icon): keeps its left edge, grows 8 px right and shrinks in that (Vinh Quang ~0.89).
FIX.vip = {post = function(label, zh, out, tr)
    local h = home(label)
    local W = h[3] + 8
    if need(label, out) * MIN > W then return nil end
    local left = h[1].x - label.pivotOffset.x * h[3]
    whole(label, W, PV.Left, left, h[1].y + (0.5 - label.pivotOffset.y) * label.height)
    label.alignment = CS.NGUIText.Alignment.Center
    return out
end}
-- 2026-11-16 (user: VIP page, "Neji" / "Gaara" sat low on the brush stroke): the reward ninja's name column
-- (RechargeCellItem/Texture/namebg/Label, turned 270, a 197 px ClampContent box, centred) is filled by the 4 Chinese
-- characters; a short Latin name starts at the column's top instead, as the Chinese does.
M.vipW = M.vipW or {} -- label -> the game's box width
M.vipY = M.vipY or {} -- label -> {the game's y, the y set here}
FIX.vipName = {post = function(label, zh, out, tr)
    -- (the game places this label itself: no home / restore. Alignment Left made the text vanish and trailing spaces
    -- are dropped: the centred text is raised along the column to start a little under the box top)
    local t, id = label.transform, K(label)
    local lp, v = t.localPosition, M.vipY[K(label)]
    local base = (v and math.abs(lp.y - v[2]) < 0.5) and v[1] or lp.y
    -- (the 197 px box, raised, reached the "Đặc quyền V…" link over it, which then drew mirrored: the box shrinks to
    -- the text first, around its centre, so the text stays put and only the box gets smaller)
    local w0 = M.vipW[id] or label.width
    M.vipW[id] = w0
    local nw = math.min(w0, math.ceil(need(label, out)) + 2)
    if label.width ~= nw then label.width = nw end
    -- (measured on 5558: the shrunk box starts at the brush stroke's head whatever its length; raised a hair more)
    local d = -math.floor(label.fontSize * 0.5) -- (user 16/11: still a little high)
    t.localPosition = UE.Vector3(lp.x, base + d, lp.z)
    M.vipY[id] = {base, base + d}
    if M.trace then UE.Debug.Log(format('NarutoLang vipName %s base=%.1f d=%.1f', out, base, d)) end
    return out
end}
-- 2026-11-16 (user: the red dot covered "V5" of "Đặc quyền V5"): the VIP page's previous-level link (BtnLeft/Sprite/
-- Label, left pivot) has its notice dot (BtnLeft/dot) placed for the short Chinese; it moves just past the text's end.
-- (user 17/11: the game puts the dot back when the page changes, after this ran: M.xtick re-places it while shown)
function M.vipDot(label, out)
    local g = label.transform.parent.parent
    local dot = g and g:Find('dot')
    if dot then
        local t, s = label.transform, label.transform.lossyScale.x
        local p = dot.position
        local x = t.position.x + (need(label, out or label.text) + 10) * s
        if math.abs(p.x - x) > 0.0005 then dot.position = UE.Vector3(x, p.y, p.z) end
    end
end
FIX.vipPrev = {post = function(label, zh, out, tr)
    M.vipDot(label, out)
    M.watch[K(label)] = {kind = 'vipdot', label = label}
    return out
end}
-- (4) the talent map's acupoint names (TalentUnitA(Clone)/Self/TalentNameLbl, a 65x37 box centred on its node, nodes
-- 186 px apart): one line inside the node; else two lines inside the node (the node is 92 px tall); else one line up
-- to 170 px (nodes are 186 px apart, so two names never meet); each shrinking at most to 0.85.
FIX.talent = {post = function(label, zh, out, tr)
    local t = label.transform
    local fs, nw = label.fontSize, 1e9
    for _, n in ipairs({'DeactiveSpr', 'ActiveSpr', 'CurrentSpr'}) do
        local c = t.parent:Find(n)
        local w = c and c:GetComponent(SPR)
        if w and w.width > 0 then nw = math.min(nw, w.width) end
    end
    if nw >= 1e9 then nw = 96 end
    local W1 = nw - 8
    local n1 = need(label, out)
    if n1 * 0.92 <= W1 then whole(label, W1); return out end
    -- the best break between words: the longer line as short as possible
    local words = {}
    for w in out:gmatch('%S+') do words[#words + 1] = w end
    if #words >= 2 and not find(out, '%[') then
        local best, bi = 1e9, nil
        for i = 1, #words - 1 do
            local a = table.concat(words, ' ', 1, i)
            local b = table.concat(words, ' ', i + 1)
            local m = math.max(need(label, a), need(label, b))
            if m < best then best, bi = m, i end
        end
        if best * MIN <= W1 and fs * 2.3 <= nw then
            whole(label, W1, nil, nil, nil, 2)
            label.height = math.floor(fs * 2.3)
            return table.concat(words, ' ', 1, bi) .. '\n' .. table.concat(words, ' ', bi + 1)
        end
    end
    if n1 * MIN <= 170 then whole(label, math.min(170, math.ceil(n1))); return out end
    return nil
end}
-- (5) a ninja's subtitle column "无" (assistNameLabel; ninjaAvatarConfig.assistname 无 = none) on the player card: shows
-- nothing, as the game's own AvatorItem.lua does for 无 (a 1 em column, "Không" scrolled).
FIX.assist = {pre = function(label, zh, tr) if zh == '无' then return '' end end, post = function() end}
-- (5b) 2026-11-01 (user, qa-cv-hide-1101): the voice-actor credit "CV竹内顺子" ("CV" + ninjaConfig.characterVoice, the
-- ninja info card's CVField and wherever else the game shows it) is hidden in every translated language, not translated:
-- the label shows nothing (the 3-cv-names-01 catalogue entries stay, unused).
local function cvText(zh) return zh ~= nil and find(zh, '^%s*CV[%s:：]*[\128-\255]') ~= nil end
-- (with its backdrop, a child Bg widget, as local-lang.lua piece() does for CVField)
FIX.cv = {pre = function(label, zh, tr)
    pcall(function()
        local bg = label.transform:Find('Bg')
        local w = bg and bg:GetComponent(typeof(CS.UIWidget))
        if w then w.enabled = false end
    end)
    return ''
end, post = function() end}
-- (6) the skin banners (avatar hall CurFashion/Name, ninja card CurFashion/Center, duel detail AllContainer/Name, skin
-- shops Avatar/Name, act exchange panels DetailPanel/Name): the ninja name column (NinjaName / NinjaNamLblskinLb /
-- RwmbNameLblskinLb, 2 characters, 21x40) runs on along the banner, at most 1.8x, and the dot group under it (Sprite:
-- dot + assistNameLabel) moves down by what it took more ("Tsunade" scrolled in 42 px over "Bách Hào").
local function dotUnder(label)
    local t = label.transform
    local grp = child(t.parent, '^Sprite$')
    if grp == nil then return nil end
    -- (in the label's own unturned box: home() is taken before its first layout)
    local h, q = home(label), hpos(grp)
    local px = (h[2]:GetHashCode() % 3) / 2
    local cx = h[1].x + (0.5 - px) * h[3]
    local lp = h[1]
    if q.y < lp.y and math.abs(q.x - cx) < 30 then return grp end
end
FIX.ninjaName = {post = function(label, zh, out, tr)
    local id, t = K(label), label.transform
    local v = M.vert[id]
    local grp = dotUnder(label)
    if v == nil or grp == nil or v[4] > 60 or label.fontSize > 24 then return nil end
    local sub = grp:Find('assistNameLabel')
    local gh = hpos(grp)
    local lh = home(label)
    local fs = label.fontSize
    local len0 = v[4]
    local n = need(label, out)
    local len = math.min(math.ceil(n), math.floor(len0 * 1.8))
    if n * MIN > len then grp.localPosition = gh; return nil end
    -- (the free length above the subtitle: from the name's top to the subtitle's top, less 0.3 em)
    local free = lh[1].y - gh.y - (sub and sub.gameObject.activeSelf and sub.localPosition.y or 7) - fs * 0.3
    local d = math.max(0, len - free)
    grp.localPosition = UE.Vector3(gh.x, gh.y - d, gh.z)
    if len > label.width or M.marquee[id] then whole(label, len) end
    return out
end}
-- (7) Japanese: the duel task tabs (DuoTaskItem/Lb, a 30x106 column, 中级任务 / 每日首胜 ...) stay a column of kanji as in
-- Chinese and shrink in it ("毎日の初勝利", 6 characters, is 2 px longer than the column) instead of scrolling.
FIX.duoTab = {post = function(label, zh, out, tr)
    if not find(out, '[\227-\233]') then return nil end
    M.marquee[K(label)] = nil
    label.overflowMethod = OV.ShrinkContent
    return out
end}
-- (8) qa-fix-1031 #4: a link with its icon in front (Wish Hunt tab: "[u]奖池" / the wish shop link,
-- ButtonAward|ButtonShop/Container/Label, pivot left, its 36 px icon "Sprite" over the first letters: "ùm giải"): the
-- label starts 0.15 em after the icon. Only when the icon straddles the label's left edge.
FIX.iconLink = {post = function(label, zh, out, tr)
    local t = label.transform
    local ic = t.parent:Find('Sprite')
    local sp = ic and ic.gameObject.activeSelf and ic:GetComponent(SPR)
    if sp == nil or sp.width > label.fontSize * 2.5 then return nil end
    local s1, s2 = spanIn(t.parent, sp)
    local lp = t.localPosition
    local left = lp.x - label.pivotOffset.x * label.width
    if not (s1 < left - 1 and s2 > left + 1) then return nil end
    t.localPosition = UE.Vector3(lp.x + s2 + math.floor(label.fontSize * 0.15) - left, lp.y, lp.z)
    return nil
end}
-- (8b) qa-fix-1101k: the accessory popup's name (AccessoryDetail/AccessoryItem/Name, ResizeFreely, placed by the game
-- around a point over the item icon: "Đai lưng Kiên Nghị Truyền Thuyết" covered the icon, ja's ran under the lock icon)
-- lies between the icon frame and the lock, shrinking to fit.
local function activeSprite(t, depth)
    if t == nil or not t.gameObject.activeInHierarchy then return nil end
    local s = t:GetComponent(SPR)
    if s ~= nil and s.enabled then return s end
    if depth <= 0 then return nil end
    for i = 0, t.childCount - 1 do
        local r = activeSprite(t:GetChild(i), depth - 1)
        if r then return r end
    end
end
FIX.accName = {post = function(label, zh, out, tr)
    local t = label.transform
    local p = t.parent
    local bd = p:Find('Border') or p:Find('Bg')
    local lk = p.parent and activeSprite(p.parent:Find('LockerContainer'), 3)
    local bs = bd and bd:GetComponent(SPR)
    if bs == nil or lk == nil then return nil end
    local m = label.fontSize * 0.3
    local x0 = select(2, spanIn(p, bs)) + m
    local x1 = spanIn(p, lk) - m
    if x1 - x0 < label.fontSize * 3 then return nil end
    local h = home(label)
    local y = h[1].y + (0 - label.pivotOffset.y) * label.height
    whole(label, x1 - x0, PV.BottomLeft, x0, y)
    return out
end}
-- (pk1206, NRT đợt 20 r122) the accessory page's six slots (AccessoryItem/Name under the slot frame, resize-freely, fs 18):
-- "Khuyên tai Bảo vệ Truyền Thuyết" ran 180 units wide over its neighbours (slots ~1.75 frames apart). The name is
-- centred under its frame, at most 1.6 frames wide, shrinking to 0.75; longer ones take two lines.
local function underAccessory(t)
    local q = t.parent
    for _ = 1, 7 do
        if q == nil then return false end
        if q.name == 'AccessoryDetail' then return false end
        if find(q.name, 'Accessor') then return true end
        q = q.parent
    end
    return false
end
local function slotFrame(t)
    for _, n in ipairs({'Border', 'Bg', 'Frame', 'bg', 'border', 'kuang', 'Kuang'}) do
        local c = t:Find(n)
        local s = c and c:GetComponent(SPR)
        if s ~= nil and s.width >= 50 then return s end
    end
end
FIX.accSlot = {post = function(label, zh, out, tr)
    local t = label.transform
    local p = t.parent
    if M.trace then
        local path, q = label.name, p
        for _ = 1, 6 do if q == nil then break end; path = q.name .. '/' .. path; q = q.parent end
        UE.Debug.Log('NarutoLang accSlot path ' .. path)
    end
    if M.accFs and M.accFs[K(label)] then label.fontSize = 18 end -- (qa1209) measure at the game's size
    local bs = slotFrame(p) or (p.parent and slotFrame(p.parent))
    if bs == nil or find(out, '\n', 1, true) then return nil end
    local a, b = spanIn(p, bs)
    local W = (b - a) * 1.6
    if need(label, out) <= W then return nil end
    -- the game puts the label back to resize-freely after the text is set: break the name in two at the space that
    -- balances the lines (a resize-freely label takes the widest line), the box's own size kept
    local best, bw
    local i = 1
    while true do
        local j = find(out, ' ', i, true)
        if j == nil then break end
        local w = math.max(need(label, out:sub(1, j - 1)), need(label, out:sub(j + 1)))
        if bw == nil or w < bw then best, bw = j, w end
        i = j + 1
    end
    if M.trace then UE.Debug.Log(format('NarutoLang accSlot W=%.1f split=%s w=%s', W, tostring(best), tostring(bw))) end
    if best == nil then return nil end
    M.marquee[K(label)] = nil
    -- the second line goes below: the label hangs from where its single line's top was (it grew up over the icon)
    local h = home(label)
    M.accTop = M.accTop or {}
    local top = M.accTop[K(label)] or h[1].y + (1 - label.pivotOffset.y) * label.fontSize
    M.accTop[K(label)] = top
    label.overflowMethod = OV.ResizeFreely
    label.rawPivot = PV.Top
    label.transform.localPosition = UE.Vector3(h[1].x, top, h[1].z)
    -- (qa1209: the top row's second line hid under the slot below: 15 instead of 18 keeps both lines in the gap)
    if find(p.name, '^AE[123]$') then M.accFs = M.accFs or {}; M.accFs[K(label)] = true; label.fontSize = 15 end
    return out:sub(1, best - 1) .. '\n' .. out:sub(best + 1)
end}
-- (guide1106) 忍界指引 SystemTipsView: the one-line description above the preview grew over the tab column on the left. A long
-- one keeps to the banner (icon included), shrinking, in two lines when even 0.85 of the size does not fit.
local TIPDESC_W, TIPDESC_X = 615, -24 -- UI units (1 unit = 1.125 px at 1280x720): the banner minus the icon, its centre
local function underSystemTips(t)
    for _ = 1, 8 do
        t = t and t.parent
        if t == nil then return false end
        if find(t.name, 'SystemTips') then return true end
    end
    return false
end
-- (tip1119, user 19/11: the profile's 经验获取 tip, ActivityTipViewTwoPart content1 / content2, w264) the rules paragraph
-- (content2) grew to 538 px wide and ran out of its dark box; the original wraps it inside the box like content1. It keeps
-- content1's width and grows downwards.
FIX.tipTwo = {post = function(label, zh, out, tr)
    local c1 = label.transform.parent:Find('content1')
    local l1 = c1 and c1:GetComponent(typeof(L))
    if l1 == nil or l1.width < label.fontSize * 6 then return nil end
    -- (the Chinese's lines at this width, 1.35x room, then the text shrinks: grown downwards it ran off the screen)
    local w, fs = l1.width, label.fontSize
    local zl = 0
    for line in ((zh or '') .. '\n'):gmatch('([^\n]*)\n') do zl = zl + math.max(1, math.ceil(ems(line, 'game') * fs / w)) end
    -- (full size, as tall as its lines: a ShrinkContent box got its height reset by the game and the text shrank to ~60%)
    label.overflowMethod = OV.ResizeHeight
    if label.width ~= w then label.width = w end
    -- (the game placed content2 under the divider of its first layout, made for the placeholder text: 100 px too low
    -- once content1 got its real height) it starts under content1, as far below it as content1 is below the title line
    local sp1 = label.transform.parent:Find('Spilt1')
    if sp1 and c1.gameObject.activeSelf and (label.pivot == PV.Top or label.pivot == PV.TopLeft) then
        M.tipTwo = M.tipTwo or {}; M.tipTwo[K(label)] = label
        local y = c1.localPosition.y - l1.height - 16
        local lp = label.transform.localPosition
        if math.abs(lp.y - y) > 2 then label.transform.localPosition = UE.Vector3(lp.x, y, lp.z) end
    end
    if M.trace then
        local p = label.transform.parent
        local s = {}
        for i = 0, p.childCount - 1 do
            local c = p:GetChild(i); local w = c:GetComponent(typeof(CS.UIWidget))
            s[#s + 1] = format('%s y=%.0f h=%s pv=%s', c.name, c.localPosition.y, w and tostring(w.height) or '-', w and tostring(w.pivot) or '-')
        end
        UE.Debug.Log('NarutoLang tipTwo ' .. p.name .. ' | ' .. table.concat(s, ' ; '))
    end
    return out
end}
FIX.tipDesc = {post = function(label, zh, out, tr)
    local n = need(label, out)
    if n <= TIPDESC_W then return nil end
    whole(label, TIPDESC_W, PV.Center, TIPDESC_X, nil, n * MIN > TIPDESC_W and 2 or 1)
    return out
end}
-- (8c) qa-fix-1101k: the VIP page's moderation line (Rightground/DeviceApdaterR/DescT, right pivot, its "!" icon
-- BottomTips/Sprite placed before its first letter) grew left over the Support link (OpenPayUrlContainer/Label): en
-- "Sup!o". It keeps clear of the link (icon + 0.6 em), short wording first, else shrinking.
FIX.descT = {post = function(label, zh, out, tr)
    local t = label.transform
    local p = t.parent
    local sl, ic = p:Find('OpenPayUrlContainer/Label'), p:Find('BottomTips/Sprite')
    local l2, is = sl and sl:GetComponent(typeof(L)), ic and ic:GetComponent(SPR)
    if l2 == nil or is == nil or not sl.gameObject.activeInHierarchy then return nil end
    local _, a = spanIn(p, l2)
    local i1, i2 = spanIn(p, is)
    local lp = t.localPosition
    local right = lp.x + (1 - label.pivotOffset.x) * label.width
    local W = right - a - (i2 - i1) - label.fontSize * 0.8
    if W < label.fontSize * 4 or need(label, out) <= W then return nil end
    local s = out
    local sh = shortOf(zh)
    if sh and need(label, sh) <= W then s = sh end
    whole(label, W)
    label.alignment = CS.NGUIText.Alignment.Right
    return s
end}
-- (8d) qa-fix-1101k: the duel line-up's turned right tabs (Tabs/Tab*/NormalSprite/NormalLabel, SelectedSprite/
-- SelectedLabel): th "สัตว์อัญเชิญ" ran past its tab into the next one; a tab name keeps to 0.9 of its tab's length.
-- (8x) qa-1102c: act 470's bottom links (Hole/StrategyBtn|AwardBtn/Container: icon + centred "[u]活动攻略[/u]"): the long
-- "Cẩm nang sự kiện" / "Thưởng nhiệm vụ" grew over their icons. They take the short wording (_short) in a box as wide as the
-- text, started a little after the icon (FIX.iconLink).
-- (pvetip1118, user 18/11: the lobby PVE bubble ElementEntry_PVE/ScaleContainer/Tbg/Label 新的冒险等待着你！, 162 px, fs18,
-- resize-freely) the Vietnamese ran as a marquee under the bubble's arrow. It keeps the Chinese box: the short wording
-- when the full one does not fit, shrunk into the original width.
-- (bubble1120, user 20/11: "Phiêu lưu mới đang chờ!" sat left of the bubble's middle) the text is centred on the bubble
-- sprite (Tbg, its parent) and may use the bubble less 0.8 em a side.
FIX.boxShort = {post = function(label, zh, out, tr)
    local W = home(label)[3]
    if W == nil or W < label.fontSize * 3 then return nil end
    local bg = label.transform.parent and label.transform.parent:GetComponent(typeof(CS.UIWidget))
    if bg then W = math.max(W, bg.width - label.fontSize * 1.6) end
    local s = out
    local sh = shortOf(zh)
    if need(label, s) > W and sh and need(label, sh) < need(label, s) then s = sh end
    local cx
    if bg then local po = bg.pivotOffset; cx = (0.5 - po.x) * bg.width end
    whole(label, math.min(W, need(label, s) + 4), cx and PV.Center or nil, cx)
    pcall(function() label.alignment = CS.NGUIText.Alignment.Center end)
    return s
end}
-- (d21b, NRT đợt 21 r105 phụ) 神器 ArtifactItem/Scale Group/Info/Lv: the level number (Label, ResizeFreely, centred) and the
-- unit 级 (Label, a 20 px ClampContent box) beside it. "Cấp" wrapped into "Cấ / p" and a 3-digit level (178) covered its
-- first letter. The unit is one line as wide as its text, left edge 0.15 em after the number's right edge (kept by M.watch).
FIX.artLv = {post = function(label, zh, out, tr)
    whole(label, need(label, out) + 2, PV.Left)
    pcall(function() label.alignment = CS.NGUIText.Alignment.Left end)
    -- (the unit is anchored to the number; its anchors put it back each frame, so they go and the watch places it)
    pcall(function()
        label.leftAnchor.target = nil; label.rightAnchor.target = nil
        label.topAnchor.target = nil; label.bottomAnchor.target = nil
        label:ResetAnchors()
    end)
    M.watch[K(label)] = {kind = 'artLv', label = label}
    pcall(M.artLvFit, label)
    return out
end}
function M.artLvFit(label)
    local t = label.transform
    local p = t.parent
    if p == nil then return end
    for i = 0, p.childCount - 1 do
        local c = p:GetChild(i)
        local l = c ~= t and c.gameObject.activeSelf and c:GetComponent(typeof(L))
        if l and find(l.text or '', '^%d+$') then
            local _, b = spanIn(p, l)
            local x = b + label.fontSize * 0.15
            local q = t.localPosition
            if math.abs(q.x - x) > 0.5 then t.localPosition = UE.Vector3(x, q.y, q.z) end
            return
        end
    end
end
-- (bptime1215) 忍法帖 bottom line Con/Hole/InfoBtn/TimeLable "Thời gian nhiệm vụ: 24/9/2026 …" (fs22, ResizeFreely, spacingX -2,
-- room to its right up to Tổng thưởng): drawn squeezed, the letters touching. Whole text, natural spacing, one line.
FIX.bpTime = {post = function(label, zh, out, tr)
    M.marquee[K(label)] = nil
    if label.spacingX < 0 then label.spacingX = 0 end
    local sc = label.transform.localScale
    if sc.x < sc.y then label.transform.localScale = UE.Vector3(sc.y, sc.y, sc.z) end
    label.overflowMethod = OV.ResizeFreely
    pcall(function() label.maxLineCount = 1 end)
    return out
end}
-- (bond1218, user 18/12: "chổ này còn rộng cần gì cho chữ chạy") act 1339 冒险旅途 羁绊强化: the selected bond's name under the
-- card grid (RightGroup/Content/BottomGroup/LabelLb, ResizeFreely, 80 px for 少年相识) scrolled at the 1.6x-of-Chinese cap
-- ("Thời niên thiếu · Kakashi") with room up to the 详情 link on its right. It shows whole, up to 0.3 em before that link
-- (DetailsBtn), shrinking only past it.
FIX.bondName = {post = function(label, zh, out, tr)
    M.marquee[K(label)] = nil
    local n = need(label, out)
    local par = label.transform.parent
    local btn = par and par:Find('DetailsBtn')
    local room
    if btn ~= nil and btn.gameObject.activeInHierarchy then
        pcall(function()
            local b = CS.NGUIMath.CalculateRelativeWidgetBounds(par, btn)
            local lo = spanIn(par, label)
            local free = b.min.x - lo - label.fontSize * 0.3
            if b.size.x > 2 and free > label.fontSize * 2 then room = free end
        end)
    end
    if room ~= nil and n > room then
        whole(label, room)
    else
        label.overflowMethod = OV.ResizeFreely
        pcall(function() label.maxLineCount = 1 end)
    end
    return out
end}
-- (ev1218b) act 994 忍者介绍 定制 tab (TabPretendItem): the server sends jump_sys "" for both items, so the game sets GetLb to ""
-- and the original shows nothing there; ours showed the prefab's default 关注游戏内活动 translated. That default stays empty.
FIX.pretendGet = {pre = function(label, zh, tr) if zh == '关注游戏内活动' then return '' end end, post = function() end}
-- The source line under it (Container/Sprite/TujingLabelLb, two lines in its own box in the original: "招募S级…[神威连结]可获得"
-- wraps after 宇智波) was widened to one 452 px line and centred over the second diamond: it keeps its box, two lines, shrinking.
FIX.pretendWay = {pre = function(label, zh, tr) home(label) end, post = function(label, zh, out, tr)
    local h = home(label)
    whole(label, h[3], h[2], h[1].x, h[1].y, 2)
    label.height = h[4]
    pcall(function() if h[6] ~= nil then label.alignment = h[6] end end)
    return out
end}
-- (ev1218b, user 18/12: "chữ diễn thử không ngay") act 1342 精彩演示 under the demo TV (RB/Con/Hole/DemoVideoBtn/Container/Label, left
-- pivot at the Chinese's left edge): a shorter caption kept the left edge and sat off the TV's centre. It is centred where the
-- Chinese's middle was.
FIX.demoLb = {pre = function(label, zh, tr) home(label) end, post = function(label, zh, out, tr)
    local h = home(label)
    local w0 = ems(zh, 'game') * label.fontSize
    whole(label, need(label, out), PV.Center, h[1].x + w0 / 2, h[1].y)
    return out
end}
-- (ev1218b) act 1342 基础训练 / 实战体验 (TrainBtn|CombatBtn/Container/Label, left pivot, ResizeFreely, their round icon right
-- after the Chinese): "Huấn luyện cơ bản" ran over the icon. The caption keeps the Chinese's span plus 0.5 em: the short wording
-- when the full one is longer, shrinking past that.
FIX.chineseSpan = {post = function(label, zh, out, tr)
    local lim = (ems(zh, 'game') + 0.5) * label.fontSize
    if need(label, out) > lim then
        local s = shortOf(zh)
        if s ~= nil and need(label, s) < need(label, out) then out = s end
        if need(label, out) > lim then whole(label, lim) end
    end
    return out
end}
-- (d36 r121) act 1356 reward panel 招募1次 / 招募10次 (DrawOneBtn|DrawTenBtn/DeblockDesc, centred, the ticket icon at its left):
-- "Chiêu mộ 10 lần" ran under the icon; the short wording ("10 Lượt", as on the recruit tab's own buttons) when it is longer.
FIX.drawBtn = {post = function(label, zh, out, tr)
    local s = shortOf(zh)
    if s ~= nil and need(label, s) < need(label, out) then out = s end
    return out
end}
FIX.linkShort = {post = function(label, zh, out, tr)
    local s = shortOf(zh) or out
    whole(label, need(label, s))
    FIX.iconLink.post(label, zh, s, tr)
    return s
end}
-- (8y) qa-1102c: 装扮大厅 rarity tabs (ButtonContainer/ChuanShuoTab/Container/Inactive|Active/Lb, a gem icon at the tab's
-- left, Container/Icon*): "Huyền thoại" was drawn over the gem. The caption lies between the icon and the tab's right edge
-- (Inactive|Active/Spr), left-aligned, shrinking to fit (the short wording first when even 0.85 of the size is too wide).
FIX.iconTab = {post = function(label, zh, out, tr)
    local t = label.transform
    local box = t.parent
    local ic = child(box.parent, '^Icon')
    local sp = ic and ic.gameObject.activeSelf and ic:GetComponent(SPR)
    local bg = box:Find('Spr')
    local bs = bg and bg:GetComponent(SPR)
    if sp == nil or bs == nil then return nil end
    local i1, i2 = spanIn(box, sp)
    local b1, b2 = spanIn(box, bs)
    local lp = t.localPosition
    -- (rv1116: the text may overflow its 40 px box, "Truyền Thuyết": its left edge is where the drawn text starts)
    local tw = math.max(label.width, need(label, out))
    local left = lp.x + (0.5 - label.pivotOffset.x) * label.width - tw * 0.5
    if label.pivotOffset.x < 0.25 then left = lp.x end
    if i2 <= left + 1 then return nil end -- the text already starts after the icon
    local gap = math.floor(label.fontSize * 0.1)
    local x0, x1 = i2 + gap, b2 - gap * 2
    local W = x1 - x0
    if W < label.fontSize * 1.5 then return nil end
    local s = out
    local sh = shortOf(zh)
    if sh and need(label, s) * MIN > W and need(label, sh) < need(label, s) then s = sh end
    local y = lp.y + (0.5 - label.pivotOffset.y) * label.height
    whole(label, math.min(W, need(label, s)), PV.Left, x0, y)
    label.alignment = CS.NGUIText.Alignment.Left
    return s
end}
FIX.tabCol = {post = function(label, zh, out, tr)
    local t = label.transform
    local sp = t.parent:GetComponent(SPR)
    if sp == nil then return nil end
    local c = sp.worldCorners
    local a, b = 1e9, -1e9
    for k = 0, 3 do local x = t:InverseTransformPoint(c[k]).x; a = math.min(a, x); b = math.max(b, x) end
    local W = math.floor((b - a) * 0.9)
    if W < 16 or need(label, out) <= W and label.width <= W then return nil end
    local s = out
    local sh = shortOf(zh)
    if need(label, out) > W and sh and need(label, sh) < need(label, out) then s = sh end
    whole(label, W)
    return s
end}
-- (rcol1118, 备战 Sảnh chuẩn bị) the preset's row captions RightGroup/{Ninja,PsychicBeast,SecretScroll}/Spr/Lb sit in a
-- narrow upright box (2 CJK characters, one per line): a Latin word broke into one letter per line and ran over the next
-- row ("N i n j a" / "Triệu hồi" in two columns). The caption is laid along its box (turned -90, centred, shrunk to fit)
-- and kept so while it shows (the game sizes the box after this hook).
function M.rcolFit(label)
    local t = label.transform
    local sp = t.parent and t.parent:GetComponent(SPR)
    if sp == nil then return end
    local w, h = sp.width, sp.height
    if h <= w then return end
    local po = sp.pivotOffset
    local k = K(label); M.rcolFs = M.rcolFs or {}
    local fs = M.rcolFs[k] or label.fontSize; M.rcolFs[k] = fs
    -- (the box is anchored to its sprite: the anchors would size it back to the upright column every frame)
    if label.isAnchored then
        label.leftAnchor.target = nil; label.rightAnchor.target = nil; label.bottomAnchor.target = nil; label.topAnchor.target = nil
        label:ResetAnchors()
    end
    -- (set only what differs: re-setting every frame kept NGUI rebuilding the glyphs, scattered letters on 5560)
    local W, H = math.floor(h * 0.92), math.floor(math.max(fs * 1.2, w * 0.9))
    if label.maxLineCount ~= 1 then label.maxLineCount = 1 end
    if label.pivot ~= PV.Center then label.rawPivot = PV.Center end
    if math.abs(t.localEulerAngles.z - 270) > 0.5 then t.localEulerAngles = UE.Vector3(0, 0, -90) end
    local P = UE.Vector3((0.5 - po.x) * w, (0.5 - po.y) * h, 0)
    if (t.localPosition - P).sqrMagnitude > 0.01 then t.localPosition = P end
    if label.overflowMethod ~= OV.ShrinkContent then label.overflowMethod = OV.ShrinkContent end
    if label.width ~= W then label.width = W end
    if label.height ~= H then label.height = H end
    -- (ShrinkContent left "Thú triệu hồi" at full size, running over the next two rows' captions: the size is set here)
    local n = need(label, label.text) * fs / label.fontSize
    local F = n > W and math.max(10, math.floor(fs * W / n)) or fs
    if label.fontSize ~= F then label.fontSize = F end
end
FIX.rcol = {post = function(label, zh, out, tr)
    M.watch[K(label)] = {kind = 'rcol', label = label}
    local sh = shortOf(zh)
    if sh and #sh < #out then out = sh end
    local ok, e = pcall(M.rcolFit, label)
    if not ok and M.pathLog then UE.Debug.Log('NarutoPath rcol err ' .. tostring(e)) end
    return out
end}
-- (8e) qa-fix-1101k: the item link popup's name (ItemHyperLink/Container/Labels/NameLabel, a 155 px clamped box: pt
-- "Fragmentos de Sak") takes the popup's free width (to 245 px), shrinking past that.
FIX.hyperName = {post = function(label, zh, out, tr)
    if need(label, out) <= label.width then return nil end
    local t, lp = label.transform, label.transform.localPosition
    local left = lp.x - label.pivotOffset.x * label.width
    local y = lp.y + (0.5 - label.pivotOffset.y) * label.height
    whole(label, math.max(label.width, 245), PV.Left, left, y)
    label.alignment = CS.NGUIText.Alignment.Left
    return out
end}
-- (rank1121, user 21/11: 决斗场 赛季奖励 rows, pvpSeasonRewardItem*/PhaseGroup/PhaseNameLbl, a 81-150 px clamped box) "Trung
-- Nhẫn II" scrolled although the row is empty up to the score column. The name may run left-aligned up to the score box
-- (PhaseScoreRangeLbl) less half an em, shrinking only past that.
FIX.phaseName = {post = function(label, zh, out, tr)
    -- (the estimate runs a little short of the printed line: half an em more, or the game's shrink box shrank it)
    local n = need(label, out) + label.fontSize * 0.5
    if n <= label.width then return nil end
    local t = label.transform
    local sc = t.parent and t.parent:Find('PhaseScoreRangeLbl')
    local sw = sc and sc.gameObject.activeInHierarchy and sc:GetComponent(typeof(CS.UIWidget))
    if not sw then
        -- 段位奖励 rows (pvpSeasonSectionItem): no score column, the name is centred on its bar; it grows evenly about
        -- its centre up to 230 px (the reward icons start well past that).
        local W = math.floor(math.min(n, 230))
        if W <= label.width then return nil end
        local a, b = spanIn(t.parent, label)
        local lp = t.localPosition
        M.marquee[K(label)] = nil
        t.localPosition = UE.Vector3((a + b) / 2 + (label.pivotOffset.x - 0.5) * W, lp.y, lp.z)
        label.width = W
        return out
    end
    local left = spanIn(t.parent, label)
    local sleft = spanIn(t.parent, sw)
    local W = math.min(sleft - left - label.fontSize * 0.5, n)
    if W <= label.width then return nil end
    -- the box keeps its pivot, height and overflow (a shrink box set the Vietnamese line higher than the row's middle);
    -- only the width grows, x moving so the left edge stays put. The text fits, so nothing scrolls.
    M.marquee[K(label)] = nil
    W = math.floor(W)
    local lp = t.localPosition
    t.localPosition = UE.Vector3(left + label.pivotOffset.x * W, lp.y, lp.z)
    label.width = W
    label.alignment = CS.NGUIText.Alignment.Left
    return out
end}
-- (8f) qa-fix-1101k: the get-way rows' count on the stage icon (PropGetItem(Clone)/Container/NOPASS, "[ffcc00]3/3[-]次"
-- centred over the icon's foot): th "3/3 ครั้ง" ran over the icon's sides; it keeps to the icon's width.
FIX.nopass = {post = function(label, zh, out, tr)
    if need(label, out) <= 80 then return nil end
    whole(label, 80)
    return out
end}
-- (9) qa-fix-1031 #6: the recruit rebate milestones under the bags ("[FFFFFF]招募[FFCC00]{0}[FFFFFF]次",
-- Act_32_Item/Container/GetCoin/GetCoinLabel: pivot left at its plate's left edge, so "Chiêu mộ 100 lần" ran into the
-- next bag and scrolled): centred on its plate (bg2), as wide as 1.2 plates (the bags are 1.25 plates apart), shrinking
-- at most to 0.85.
FIX.rebate = {post = function(label, zh, out, tr)
    local t = label.transform
    local bg = t.parent:Find('bg2')
    local sp = bg and bg:GetComponent(SPR)
    if sp == nil then return nil end
    local c = sp.worldCorners
    local a, b = t:InverseTransformPoint(c[0]).x, t:InverseTransformPoint(c[2]).x
    local W = math.abs(b - a) * 1.2
    if need(label, out) * MIN > W then return nil end
    local mid = t.parent:InverseTransformPoint(UE.Vector3((c[0].x + c[2].x) / 2, (c[0].y + c[2].y) / 2, c[0].z))
    local h = home(label)
    local y = h[1].y + (0.5 - label.pivotOffset.y) * label.height
    whole(label, W, PV.Center, mid.x, y)
    label.alignment = CS.NGUIText.Alignment.Center
    return out
end}
-- (10) qa-fix-1031 #5 / #8: the activity centre's tab names (ActCenterNavItem(Clone)/Container/Normal/Label,
-- .../Normal/New/Label and the selected .../Selected/New/SelectLb, right-aligned at the tab's edge, the column's clip on
-- their left): a name a little too long for its box ("Tournament Gifts" in the 24 px selected tab) shrinks, at most to
-- 0.85, instead of scrolling.
-- (and the recruit tabs, RecruitTab(Clone)N/Container/Title | desc.) A right-aligned name never runs past the list's
-- clip on its left (id "Peternakan Festival", "Rekrutmen Lanjutan" lost their first letters: laid out while the list
-- slid in): the box ends 4 px inside the clip; the full name shrinks into it (at most 0.85), else the short wording,
-- else the full name down to 0.6 (smaller, but whole: better than its first letters cut).
FIX.navTab = {post = function(label, zh, out, tr)
    local id = K(label)
    local W = label.width
    local lo = clipIn(label)
    -- (and the tab's divider line, xian / FenGeXian, whose left end is the tab's visible left edge: the clips run past
    -- the screen edge, and the lists are laid out while they slide in, so the screen edge is no help)
    pcall(function()
        local t, p = label.transform, label.transform.parent
        for _ = 1, 3 do
            local d = p and (p:Find('xian') or p:Find('FenGeXian') or p:Find('Normal/FenGeXian'))
            local w = d and d:GetComponent(SPR)
            if w then local e = spanIn(t.parent, w); lo = lo and math.max(lo, e) or e; return end
            p = p and p.parent
        end
    end)
    if lo and label.pivotOffset.x >= 0.5 then -- (nav1205: centred long names too)
        local lp = label.transform.localPosition
        local right = lp.x + (1 - label.pivotOffset.x) * label.width
        local room = math.floor(right - lo - 4)
        -- (nav3: a centred name stays centred on the tab, so its box may reach no further left than the tab's edge on either
        -- side (the divider sits a little inside the clip): pt "Posto de Suprimentos de Duelo" got 149 px and lost "Posto")
        if label.pivotOffset.x < 0.6 then room = math.floor(2 * (lp.x - lo) + 8) end -- (= the right-aligned names' 107 px)
        -- (a ResizeFreely box is only as wide as its last text: the room is the limit)
        W = label.overflowMethod:GetHashCode() == 2 and room or math.min(W, room)
    end
    local n = need(label, out)
    if M.trace then UE.Debug.Log(format('NarutoLang navTab %s w=%d W=%s n=%.0f lo=%s', label.name, label.width, tostring(W), n, tostring(lo))) end
    if n <= W and not M.marquee[id] and W >= label.width then return nil end
    if W < 8 then return nil end
    local s = out
    -- (tit1206, user: tab names stay at their own size: the short wording wins as soon as the full name would shrink
    -- past 0.92; without one, the full name shrinks as before)
    if n * 0.92 > W then
        local sh = shortOf(zh)
        if sh and need(label, sh) * 0.92 <= W then s = sh elseif n * 0.6 > W then return nil end
    end
    whole(label, W)
    -- (the selected tab's shadow / outline copies follow at once: they kept scrolling the previous tab's name)
    local t = label.transform
    for i = 0, t.childCount - 1 do
        local c = t:GetChild(i):GetComponent(typeof(L))
        if c ~= nil then
            M.marquee[K(c)] = nil
            c.overflowMethod = OV.ShrinkContent
            c.width = label.width
            -- (lang1130: a taller copy wrapped the name onto 2 lines -> black smear under the selected tab)
            c.maxLineCount = 1
            if c.rawPivot ~= label.rawPivot then c.rawPivot = label.rawPivot end
            if c.height > label.height then c.height = label.height end
            M.ticking = true; pcall(function() c.text = s end); M.ticking = false
        end
    end
    return s
end}
-- (11) qa-fix-1031 #3: the notice lines under the newbie banner on the advanced recruit tab
-- (GaojiRecruitPanel/.../left/des1, des2: ResizeFreely, left-aligned): as a fixed box (the main layout's answer for a
-- long line) the game moved des1 left by its width, off screen (ja / id / ms showed nothing, ko its last words). They
-- stay ResizeFreely: the whole line when it fits 560 px, else a smaller font (at most 0.8) so it fits.
-- (17/11, Thai ninja list: "โบนัสสะสมรวม" ran under the HP icon) the collection bonus title (AdditionGroup/Detail/
-- AtkField, left pivot, the game's box reaches past the Hp icon on its right): the box stops 0.3 em before the icon,
-- the short wording first when the full one would shrink below MIN.
FIX.addTitle = {post = function(label, zh, out, tr)
    local t = label.transform
    local hp = t.parent.parent:Find('Hp')
    local sp = hp and hp.gameObject.activeSelf and hp:GetComponent(SPR)
    if sp == nil then return nil end
    local c = sp.worldCorners
    local W = math.floor(t:InverseTransformPoint(c[0]).x - label.fontSize * 0.3)
    if W < 40 then return nil end
    local s = out
    if need(label, s) * MIN > W then s = shortOf(zh) or s end
    label.overflowMethod = OV.ShrinkContent
    if label.width ~= W then label.width = W end
    return s
end}
-- (fb1120, user: "chổ này còn lỗi chữ") the empty 私聊 tip (chatview / friendview_privatechatpanel*: NoFriendTip
-- "当前没有私聊对象 / 与         对话吧！", its sibling Link "好友" [url=EnterFriend] drawn over the run of spaces): the gap
-- is made as wide as the translated link and Link is moved onto it (the tip keeps its centre, left pivot from then on).
FIX.noFriendTip = {post = function(label, zh, out, tr)
    local t = label.transform
    local function dig(x, d)
        if x == nil then return nil end
        local f = x:Find('Link')
        if f ~= nil or d == 0 then return f end
        for i = 0, x.childCount - 1 do f = dig(x:GetChild(i), d - 1); if f ~= nil then return f end end
    end
    local lt = dig(t, 1) or dig(t.parent, 2) or dig(t.parent and t.parent.parent, 3)
    local link = lt and lt:GetComponent(typeof(CS.UILabel))
    if M.trace then UE.Debug.Log(format('NarutoLang noFriendTip link=%s parent=%s', tostring(link ~= nil), lt and lt.parent.name or (t.parent and t.parent.name) or '-')) end
    if link == nil then return nil end
    local pre = match(out, '\n([^\n]-)%s%s%s+')
    if pre == nil then return nil end
    local fs = label.fontSize
    local spw = math.max(need(label, 'a a') - need(label, 'aa'), fs * 0.2)
    local ltxt = link.text or ''
    if find(ltxt, '[\228-\233]') then ltxt = translate(ltxt) or ltxt end
    ltxt = gsub(ltxt, '%[/?url[^%]]*%]', '')
    local lw = need(link, ltxt) * fs / link.fontSize
    local n = math.ceil((lw + fs * 0.4) / spw)
    local s = gsub(out, '(\n[^\n]-)%s%s%s+', '%1' .. string.rep(' ', n), 1)
    local W, line2, k = 0, '', 0
    for line in (s .. '\n'):gmatch('([^\n]*)\n') do
        k = k + 1; W = math.max(W, need(label, line)); if k == 2 then line2 = line end
    end
    -- the tip stays centred (ResizeFreely, centre pivot): line 2 starts half its width left of the centre
    local po, lp = label.pivotOffset, t.localPosition
    local gx = (0.5 - po.x) * W - need(label, line2) / 2 + need(label, pre) + (n * spw - lw) / 2
    local w = lt.parent:InverseTransformPoint(t:TransformPoint(UE.Vector3(gx, 0, 0)))
    local llp, lpo = lt.localPosition, link.pivotOffset
    lt.localPosition = UE.Vector3(w.x + lpo.x * link.width, llp.y, llp.z)
    if M.trace then UE.Debug.Log(format('NarutoLang noFriendTip n=%d W=%.0f gx=%.0f link %.0f -> %.0f', n, W, gx, llp.x, w.x + lpo.x * link.width)) end
    return s
end}
-- (recname1120, user: "cho tên nhân vật như HảiTrí cùng font với xstest01") the 战报 rows' NameLbl1 / NameLbl2: a name with
-- Vietnamese marks fell back to another face than a plain one in the game's font. Both names take the pack title face.
FIX.recName = {pre = function(label, zh, tr)
    local f = packFont('title')
    if f == nil or label.trueTypeFont == f then return nil end
    local id = K(label)
    if M.orig[id] == nil then M.orig[id] = label.trueTypeFont or false end
    if label.bitmapFont ~= nil then label.bitmapFont = nil end
    label.trueTypeFont = f
    return nil
end}
local function underRecord(t)
    for _ = 1, 8 do t = t.parent; if t == nil then return false end; if find(t.name, 'Record') then return true end end
    return false
end
-- (wait1120, user: "chổ giây còn rộng không cần cho chữ chạy") the match wait popup's WaitTimeLabel / ExpectTimeLabel (45 px,
-- sized for "12秒"): with the longer waits "12 giây" scrolled. The box grows rightwards to the text (its left edge kept).
FIX.waitTime = {post = function(label, zh, out, tr)
    local w = need(label, out) + 4
    if w <= label.width then return nil end
    local po, lp = label.pivotOffset, label.transform.localPosition
    whole(label, w, PV.Left, lp.x - po.x * label.width)
    return out
end}
-- (cd1204, sheet đợt 17 #124 / đợt 16 #88: "bộ đếm số quá nhỏ so với bản gốc") the ban screen's CountDown ("15秒",
-- ArenaForbiddenNinjaView.Update) and the ready popup's EstimatedTimeLabel ("{0}秒", ChallengeMatchConfirm) are sized for
-- the Chinese: "15 giây" was shrunk to a few px. The box grows to the text around its centre, the font size kept.
-- (ss1205, sheet đợt 18 r1) 秘卷 升级 "Hiệu ứng nâng cấp" rows: StarLevelDesc/DescN/Value1/Value2 (the value after the
-- arrow) is ResizeFreely in the prefab; once a translated value ("20 giây") went through the layout it kept a fixed narrow
-- box, the row was cut ("20 giâ") and the next scroll's number in the same label broke a digit a line ("19/2"). It stays
-- ResizeFreely, one line.
function M.voiceText()
    local id = M.voiceNow and M.voiceNow()
    local ninja = id ~= nil and M.voiceMap and M.voiceMap[id]
    if not ninja then return nil end
    local d = CS.KH.KHUtilForLua.GetNinjaData(ninja, false)
    local name = d and d.name
    if name == nil or name == '' then return nil end
    local t = translate(name)
    return (t ~= nil and t ~= '') and t or name
end
-- (the settings view is kept: after 使用 in the voice hall the game does not set this label again, M.voiceSync does)
-- (ui1205, seen on 5560 en) one-line labels that overran their box, the start cut by the panel / clip: shrunk to the
-- box. fitHome: the label's own width (预下载 sizeObj/tip 280); tabFit: the tab's box (音效 hall tabs, Tabbg 126);
-- fitTo: a fixed room (FITW: 设置 SoundGuild and 预下载 AutoSubscribe ran over their tick boxes in th (the 预下载 cell
-- titles scroll as before); the 预约奖励 ribbon).
FIX.fitHome = {post = function(label, zh, out, tr)
    local W = home(label)[3]
    if W and need(label, out) > W then whole(label, W) end
    return out
end}
-- (qa1209) the rune lists (CharmGrid/Charm_ItemN/Container: Name, Shuliang "数量:"): "Phù văn Sinh Lực Truyền Thuyết I" ran
-- into the next cell (list) or out of the clipped panel (合成); "Số lượng:" ran over the count beside it (46 wide)
local RUNEWORD = {vi = {'Phù văn ', ''}, en = {' Rune', ''}, id = {'Rune ', ''}, ms = {'Rune ', ''}, pt = {'Runa ', ''},
    th = {'รูน', ''}, ko = {' 룬', ''}}
local function runeFit(W) return {pre = function(label, zh, tr) -- (the game puts the overflow back: the font shrinks instead)
    if type(tr) ~= 'string' then return nil end
    M.aeNames = M.aeNames or {}; M.aeNames[K(label)] = label -- (the 合成 list writes the Chinese back outside the hook: r18's sweep)
    local h = home(label)
    if h[7] == nil then h[7] = label.fontSize end
    label.fontSize = h[7]
    local out, n = tr, need(label, tr)
    if n > W then -- the cell's icon already says "rune": the word goes before the font shrinks
        local w = RUNEWORD[M.loaded]
        if w then out = gsub(out, w[1], w[2], 1); n = need(label, out) end
        if n > W then label.fontSize = math.max(13, math.floor(h[7] * W / n)) end
        label.overflowMethod = OV.ResizeFreely
    end
    return out
end} end
FIX.runeName, FIX.runeTip = runeFit(136), runeFit(166) -- (runeTip: CharmInfoView's name, up to the lock icon)
-- (rune1210, dot29: CharmMountView 镶嵌) the list cell's name (CharmItemProto/Container/Name, 108 px) ends at the cell's
-- edge: "Phòng thủ Truyền Thuyết I" was cut by the list panel. The slots round the circle
-- (Slots/CharmSlotN/Container/ItemCon/Name, 64 px fs16, centred under the icon) ran as marquees cut at both ends
-- ("n Phí Độn Truyền Thuyết II"): the rune word goes (the icon says it), two lines of 128 px hanging from the same top.
FIX.runeCell = runeFit(112)
FIX.runeSlot = {post = function(label, zh, out, tr)
    if type(out) ~= 'string' then return out end
    local w = RUNEWORD[M.loaded]
    if w then out = gsub(out, w[1], w[2], 1) end
    M.marquee[K(label)] = nil
    local h = home(label)
    if h[7] == nil then h[7] = label.fontSize end
    local W = 128
    label.fontSize = math.min(h[7], 15)
    local n = need(label, out)
    if n > W * 2 - 16 then label.fontSize = math.max(12, math.floor(label.fontSize * (W * 2 - 16) / n)) end
    label.overflowMethod = OV.ResizeHeight
    label.width = W
    pcall(function() label.maxLineCount = 2 end)
    label.rawPivot = PV.Top
    label.transform.localPosition = UE.Vector3(0, -36.8, 0)
    return out
end}
FIX.sweepReg = {pre = function(label, zh, tr) M.aeNames = M.aeNames or {}; M.aeNames[K(label)] = label; return nil end}
-- (qa1209) the adventure chapter-reward list (LevelSelectRewardNotReceivedItem/ChapterLb2, ShrinkContent 175): "Kỳ Thi
-- Trung Nhẫn bắt đầu" ran over the 查看 icon on its right; the name ends 6 units before it
FIX.chapName = {post = function(label, zh, out, tr)
    if type(out) ~= 'string' then return out end
    local p = label.transform.parent
    local b = p and p:Find('ChaKanBtn/Sprite')
    local w = b and b:GetComponent(typeof(CS.UIWidget))
    if w == nil then return out end
    local c = p:Find('ChapterLb')
    local cw = c and c:GetComponent(typeof(CS.UILabel))
    if cw == nil then return out end
    local x0 = select(2, spanIn(p, cw)) + 8
    local x1 = spanIn(p, w) - 6
    local h = home(label)
    if h[7] == nil then h[7] = label.fontSize end
    label.fontSize = h[7]
    local W = x1 - x0
    local n = need(label, out)
    if W > h[7] * 3 and n > W then
        -- the game resets the box: the name hangs from just after "Chương 3:" and its font shrinks to end before 查看
        label.fontSize = math.max(12, math.floor(h[7] * W / n))
        label.overflowMethod = OV.ResizeFreely
        label.rawPivot = PV.Left
        local lp = label.transform.localPosition
        label.transform.localPosition = UE.Vector3(x0, lp.y, lp.z)
    end
    return out
end}
local RUNEQTY = {vi = 'SL:', en = 'Qty:', id = 'Jml:', ms = 'Jml:', pt = 'Qtd:'}
FIX.runeQty = {post = function(label, zh, out, tr)
    if type(out) ~= 'string' then return out end
    local o = RUNEQTY[M.loaded] or out
    local W = (home(label)[3] or 46) + 6
    if need(label, o) > W then whole(label, W) end
    return o
end}
-- (dot27 r237) shrink into the wider of the label's home width and the width the game gave it (ClampContent cut it)
FIX.fitWide = {post = function(label, zh, out, tr)
    local W = math.max(home(label)[3] or 0, label.width)
    if need(label, out) > W then whole(label, W) end
    return out
end}
-- (dot27 r237) the 多选一 popup names (NinjaWeaponSaleMultipetItem/ItemN/Lb_Name, 144 wide, ResizeFreely put back by the
-- game): the font shrinks until the name ends before the tick box (190 units from the label's left edge)
FIX.fitFont = {post = function(label, zh, out, tr)
    if type(out) ~= 'string' then return out end
    local h = home(label)
    if h[7] == nil then h[7] = label.fontSize end
    label.fontSize = h[7]
    local n = need(label, out)
    if n > 190 then label.fontSize = math.max(10, math.floor(h[7] * 190 / n)) end
    return out
end}
FIX.tabFit = {post = function(label, zh, out, tr)
    local tab = label.transform.parent and label.transform.parent.parent
    local sl = tab and tab:Find('HighLight/HighLight') -- (Tabbg 126: the tab's own box)
    local bg = sl and sl:GetComponent(typeof(CS.UIWidget))
    local W = bg and bg.width - 12 or home(label)[3]
    if W and W > label.fontSize * 2 and need(label, out) > W then whole(label, W) end
    return out
end}
FIX.duoRep = {post = function(label, zh, out, tr) -- (duo1226: its own span; a longer word shrinks instead of scrolling)
    if type(tr) == 'string' and need(label, tr) > 100 then whole(label, 100); return tr end
    return out
end}
-- (duo1226) the ribbon (50 px, two Chinese characters) grows rightwards to its words, its left edge kept
FIX.zoneSelf = {post = function(label, zh, out, tr)
    local sp = label.transform.parent:GetComponent(typeof(CS.UIWidget))
    local w = need(label, out)
    if sp == nil or w <= 46 then return out end
    w = math.min(math.ceil(w), 84)
    sp.pivot = CS.UIWidget.Pivot.Left; sp.width = w + 8
    whole(label, w, CS.UIWidget.Pivot.Left, 4)
    return out
end}
local FITW = {SoundGuild = 165, AutoSubscribe = 176, Label = 92} -- (Label: the 预约奖励 ribbon, turned 270)
FIX.fitTo = {post = function(label, zh, out, tr)
    local W = FITW[label.name] or 165
    if need(label, out) > W then whole(label, W) end
    return out
end}
-- (dot27 r172) the 10-draw result names (DrawCardResultItem(Clone)|chestN/daoju/Container/nameLabel, 126x18 fs18, the
-- cells 122 px apart): "Mảnh Itachi[Akatsuki: Chu Tước]" ran into the next cells. Up to 1.4x of DRAW_W the name shrinks on
-- one line; longer it takes two lines (top kept) and the widgets under it (the "(13/100)" count) move down by the added height.
local DRAW_W = 116
M.CJKT = { -- (dot28 r35) zh pattern -> template key of M.nt
    {'^当前(.+)随机镶嵌覆盖了(.+)，是否保留本次镶嵌结果$', '当前{0}随机镶嵌覆盖了{1}，是否保留本次镶嵌结果'},
    {'^当前(.+)随机镶嵌覆盖了(.+)，是否保留本次镶嵌结果？$', '当前{0}随机镶嵌覆盖了{1}，是否保留本次镶嵌结果'},
    {'^成功镶嵌(.+)，同时覆盖了(.+)$', '成功镶嵌{0}，同时覆盖了{1}'},
}
FIX.drawName = {post = function(label, zh, out, tr)
    if type(out) ~= 'string' then return out end
    local h = home(label)
    local t, p = label.transform, label.transform.parent
    if h[7] == nil then h[7] = label.fontSize end
    M.marquee[K(label)] = nil
    label.fontSize = h[7]; label.height = h[4]; t.localPosition = h[1]
    local n, extra = need(label, out), 0
    if n > h[3] then
        -- the game puts the overflow back after the text is set, so the lines and the size are set here: past 1.4x of
        -- DRAW_W two lines (broken where the wider line is narrowest), and the font shrunk until the longest line fits
        local a, b = out, nil
        if n > DRAW_W * 1.4 then
            -- the break (a space, or before "[") that makes the wider of the two lines narrowest
            local best, bw = nil, nil
            for k in string.gmatch(out, '()[ %[]') do
                if k > 1 and not find(out, '^%[%x%x%x%x%x%x%]', k) and not find(out, '^%[%-%]', k) then
                    local x, y = out:sub(1, k - 1), out:sub(k):gsub('^ ', '')
                    local w = math.max(need(label, x), need(label, y))
                    if bw == nil or w < bw then best, bw = k, w end
                end
            end
            if best then a, b = out:sub(1, best - 1), out:sub(best):gsub('^ ', '') end
        end
        local w = math.max(need(label, a), b and need(label, b) or 0)
        local fs = math.max(10, math.min(h[7], math.floor(h[7] * DRAW_W / w)))
        label.fontSize = fs
        if b then
            out = a .. '\n' .. b
            local H = fs * 2 + 2
            local k = 1 - label.pivotOffset.y
            local top = h[1].y + k * h[4]
            label.height = H
            t.localPosition = UE.Vector3(h[1].x, top - k * H, h[1].z)
            extra = H - h[4]
        end
    end
    local ly = h[1].y - (1 - label.pivotOffset.y) * h[4] -- the name's home bottom, in p's space
    for i = 0, p.childCount - 1 do
        local c = p:GetChild(i)
        if c ~= t and c:GetComponent(typeof(CS.UIWidget)) ~= nil then
            local o = hpos(c)
            if o.y < ly then c.localPosition = UE.Vector3(o.x, o.y - extra, o.z) end
        end
    end
    return out
end}
FIX.voiceName = {post = function(label, zh, out, tr)
    M.voiceLabel = label
    return M.voiceText() or out
end}
FIX.freeVal = {post = function(label, zh, out, tr)
    M.marquee[K(label)] = nil
    if label.overflowMethod ~= OV.ResizeFreely then label.overflowMethod = OV.ResizeFreely end
    pcall(function() label.maxLineCount = 1 end)
    return out
end}
-- (seal1206, user via NRT: "15 giây đếm ngược giữ như bản gốc để dễ nhìn") the ban screen's CountDown sits on the red
-- seal over the title in a digits-only font: the game writes "8秒" and the original shows a big "8" (no 秒 glyph).
-- cd1204 turned "8 giây" into a ShrinkContent box, the number drawn tiny. The label shows the number alone, its box
-- and font size as the game made them: a pre rule, so the shared layout (adjust: the pack font, ShrinkContent) never
-- touches it (seen on 5558 with a post rule: "2" in the pack font, small at the seal's top edge).
-- (d16r3) a label drawn in an image font (NGUI UIFont from a sprite atlas, not dynamic): the seal digits
local function imageDigits(label)
    local ok, r = pcall(function() local bf = label.bitmapFont; return bf ~= nil and not bf.isDynamic end)
    if M.trace then UE.Debug.Log(format('NarutoLang d16r3 %s ok=%s img=%s', label.name, tostring(ok), tostring(r))) end
    return ok and r == true
end
FIX.cdSeal = {pre = function(label, zh, tr)
    return string.match(zh, '^(%d+)秒$')
end, post = function() end}
FIX.cdNum = {pre = function(label, zh, tr)
    return string.match(zh, '^([%d%.]+)秒$')
end, post = function() end}
FIX.cdGrow = {post = function(label, zh, out, tr)
    local w = need(label, out) + 4
    if w <= label.width then return nil end
    local po, lp = label.pivotOffset, label.transform.localPosition
    whole(label, w, PV.Center, lp.x + (0.5 - po.x) * label.width, lp.y + (0.5 - po.y) * label.height)
    return out
end}
-- (17/11, user: Thai "การผจญภัยครั้งใหม่รอคุณอยู่!" ran out of its bubble) the Adventure button's tip
-- (ElementEntry_PVE/ScaleContainer/Tbg: sliced 206 px box, its Label ResizeFreely, arrow T at the box's right part
-- pointing at the button): the box grows to the text, leftwards only, so its right edge and the arrow stay put.
-- (17/11) the options' names (Examine|Update/NameLb, centred box) started under their tick box (KHToggle/background):
-- the text starts 0.3 em after the box.
FIX.fixName = {post = function(label, zh, out, tr)
    local t = label.transform
    local bx = t.parent:Find('KHToggle/background')
    local sp = bx and bx:GetComponent(SPR)
    if sp == nil then return nil end
    local s1, s2 = spanIn(t.parent, sp)
    local n = math.ceil(need(label, out))
    local lp = t.localPosition
    local left = lp.x - label.pivotOffset.x * label.width + (label.width - math.min(n, label.width)) * label.pivotOffset.x
    local want = s2 + math.floor(label.fontSize * 0.3)
    if left >= want then return nil end
    t.localPosition = UE.Vector3(lp.x + want - left, lp.y, lp.z)
    return nil
end}
-- (17/11, sheet đợt 3 #5: 通灵 → 设置出战 took 3-4 s to open, every time) the beast cells of the summon order list
-- (SelectBattlePetItem(Clone)/Container/[No]AssistNameObj/Name|SkillName|SuffixName, ~200 labels in ~40 cells): the main
-- layout read every widget of the whole grid for each label (8-40 ms each; 3.3 s of the 3.6 s). These labels are laid
-- out here: the title face, ResizeFreely, shrunk to PET_ROOM when longer. Their texts are set while the cells are still
-- unplaced (every cell at the grid's origin), so the room is the cell's measured one: 125 px from the label's left edge
-- (left pivot) to the "!" button, less 0.3 em.
local PET_ROOM = 125
FIX.petCell = {pre = function(label, zh, tr)
    if find(tr, '[\228-\233]') and M.loaded ~= 'ja' then return nil end -- (Chinese left in it: the main layout's game font)
    local f = packFont('title')
    if f == nil or label.pivotOffset.x > 0.01 then return nil end
    if label.trueTypeFont ~= f then
        local id = K(label)
        if M.orig[id] == nil then M.orig[id] = label.trueTypeFont or false end
        label.trueTypeFont = f
    end
    local room = math.floor(PET_ROOM - label.fontSize * 0.3)
    -- (the 「」 suffix row is above the "!" button, and its closing bracket is placed after the text: it stays free)
    if label.name ~= 'SuffixName' and need(label, tr) > room then
        label.overflowMethod = OV.ShrinkContent
        label.width = room
    else
        label.overflowMethod = OV.ResizeFreely
    end
    return tr
end}
-- (17/11, user, ja login repair popup: the option notes ran past the 474 px panel on both sides) the self-repair
-- options' notes (KHFixRecovery/.../Examine|Update/TipsLb, one line made as wide as the text) wrap in the panel: at
-- most 440 px and two lines, shrinking to fit.
FIX.fixTips = {post = function(label, zh, out, tr)
    local W = 440
    if need(label, out) <= W then return nil end
    M.marquee[K(label)] = nil
    label.overflowMethod = OV.ShrinkContent
    label.width = W
    label.height = math.floor(label.fontSize * 2.7)
    pcall(function() label.maxLineCount = 2 end)
    return out
end}
-- (ctab1119, 备战 Sảnh chuẩn bị) the left menu (Tab{Ban,Ninja,PsychicBeast,SecretScroll,MoreSetting}/Container/Normal|Selected/Lb,
-- one 98x24 line at size 24): "Cấm hay dùng" / "Bí kíp hay dùng" were cut ("Cấm hay dùn"). They take two lines of the
-- button, shrinking to fit.
local CTAB = {TabBan = true, TabNinja = true, TabPsychicBeast = true, TabSecretScroll = true, TabMoreSetting = true}
FIX.ctab = {post = function(label, zh, out, tr)
    local W = math.max(label.width, 96)
    if need(label, out) <= W then return nil end
    M.marquee[K(label)] = nil
    label.overflowMethod = OV.ShrinkContent
    label.width = W
    label.height = math.floor(label.fontSize * 2.1)
    pcall(function() label.maxLineCount = 2 end)
    return out
end}
-- (19/11) 均衡 ban/pick: the scroll name under each ninja (ContainerPickNj/*PickPlayerN/NameInfo/LblMjName, 154 px, fs18)
-- ran as a marquee clipped at both ends ("n Thuật: Tứ Chi Trọng Phon"): one line, shrunk to its box instead.
FIX.mjName = {post = function(label, zh, out, tr)
    local sh = shortOf(zh)
    if sh and need(label, out) > label.width and #sh < #out then out = sh end
    M.marquee[K(label)] = nil
    pcall(function() label.maxLineCount = 1 end)
    label.overflowMethod = OV.ShrinkContent
    return out
end}
-- (tt1124, user: the decoration hall's item names ran as marquees cut at both ends: "ăn Choàng Konohamaru",
-- "g Long Ngự Nhẫn·Tobirama", "ện kết quả: Trường Dạ Lưu Quan"). The cell's name (AvatarHall*Item/ScaleGroup/namelbl,
-- ResultSceneItem / StandbyPostureItem /Container/Name, EffectItemN/Item/effectName, ...) is one line shrunk to the
-- marquee's box; a results-screen theme drops its "Giao diện kết quả:" prefix (the tab says it) when it is too long.
local CELLNAME = {['namelbl|ScaleGroup'] = true, ['Name|Container'] = true, ['effectName|Item'] = true, ['NameT|Item'] = true}
-- (tt1124b, user: still hard to read) the names are 4 px larger than the game's (16 -> 20 on the small cards), in a
-- fixed box per cell kind (the marquee's box when there is one); a name whose Chinese has a "<kind>：" prefix
-- (结算装扮：, 主场景：, 胜负已分：...) drops the translated prefix, the tab says it; a long "<effect> - <ninja>" (zh
-- "·") drops the ninja when it would shrink below 85%.
local CELLBOX = {namelbl = 122, Name = 182, effectName = 186, NameT = 300}
M.cellFs = M.cellFs or {}
-- (the game sets the name again on the same label (recycled cells): back to the game's own font size and overflow
-- first, or adjust() found the 24 px text too long for the shrink box and left the Chinese)
local function cellLay(label, zh, tr)
    local id = K(label)
    local box = CELLBOX[label.name]
    local g = label.transform.parent and label.transform.parent.parent
    if g ~= nil and g.name == 'Btn' then box = 300 end -- (the duel curtains' wide cards, AvatarHallBattleCurtainItem/Btn)
    if not box or type(tr) ~= 'string' or tr == '' then return nil end
    local fs = M.cellFs[id] or label.fontSize
    M.cellFs[id] = fs
    local out = tr
    if zh and (find(zh, '：') or find(zh, ':')) then
        local s = match(out, '^[^:：]+[:：]%s*(.+)$')
        if s then out = s end
    end
    local f = packFont('title')
    if f ~= nil and label.trueTypeFont ~= f then
        if M.orig[id] == nil then M.orig[id] = label.trueTypeFont or false end
        label.trueTypeFont = f
    end
    if label.fontSize ~= fs + 4 then label.fontSize = fs + 4 end
    if zh and find(zh, '·') and need(label, out) > box / 0.85 then
        local s = match(out, '^(.-)%s+%-%s+[^%-]+$') or match(out, '^(.-)%s*\194\183%s*[^\194]+$')
        if s and s ~= '' then out = s end
    end
    M.marquee[id] = nil
    pcall(function() label.maxLineCount = 1 end)
    label.overflowMethod = OV.ShrinkContent
    label.width = box
    M.cellOut = M.cellOut or {}
    M.cellOut[id] = out
    return out
end
FIX.cellName = {pre = cellLay, post = function() return nil end}
-- (tt1124) the emoji cells' 永久有效 "Vĩnh viễn" (LabelContainer/timeLbl, a 48 px ClampContent box at the cell's right)
-- scrolled under the tick box ("ĩnh viễn"): 80 px, its right edge kept, shrunk to fit.
FIX.emojiTime = {post = function(label, zh, out, tr)
    local id = K(label)
    if not M.marquee[id] then return nil end
    M.marquee[id] = nil
    local t, w0 = label.transform, label.width
    local W = math.max(w0, 80)
    local px, lp = label.pivotOffset.x, t.localPosition
    label.overflowMethod = OV.ShrinkContent
    label.width = W
    t.localPosition = UE.Vector3(lp.x - (W - w0) * (1 - px), lp.y, lp.z)
    pcall(function() label.maxLineCount = 1 end)
    return out
end}
M.pveTip = M.pveTip or {}
function M.pveFit(label, out)
    local bg = label.transform.parent
    local w = bg and bg:GetComponent(SPR)
    if w == nil then return end
    local id, T = K(bg), bg:Find('T')
    local v = M.pveTip[id]
    if v == nil then
        v = {w.width, bg.localPosition.x, T and T.localPosition.x or 0}
        M.pveTip[id] = v
    end
    -- (on 5560 the label had been turned right-pivoted at the box centre, so the text ran out on the left)
    if label.pivot ~= PV.Center then label.pivot = PV.Center end
    local lp = label.transform.localPosition
    if math.abs(lp.x) > 0.5 then label.transform.localPosition = UE.Vector3(0, lp.y, lp.z) end
    local nw = math.max(v[1], math.ceil(need(label, out or label.text)) + 30)
    if nw % 2 == 1 then nw = nw + 1 end
    if w.width ~= nw then w.width = nw end
    local d = (nw - v[1]) / 2
    local p = bg.localPosition
    if math.abs(p.x - (v[2] - d)) > 0.5 then bg.localPosition = UE.Vector3(v[2] - d, p.y, p.z) end
    if T then
        local q = T.localPosition
        if math.abs(q.x - (v[3] + d)) > 0.5 then T.localPosition = UE.Vector3(v[3] + d, q.y, q.z) end
    end
end
FIX.pveTip = {post = function(label, zh, out, tr)
    M.pveFit(label, out)
    M.watch[K(label)] = {kind = 'pvetip', label = label}
    return out
end}
-- (17/11, user: Thai building bubble "ท้าทายรับEXP, ..." drawn tiny) the lobby building bubble (embededinside/bubbletip:
-- BubbleTip/group/bg/Content, the game sizes the box for the Chinese and the text was shrunk into it): the text keeps
-- its font size on one line (up to 400 px, else wrapped on two), the box grows around it and its X follows the right
-- edge. The game re-sizes the box after setting the text, so M.xtick keeps it while shown.
function M.bubbleFit(label, out)
    local bg = label.transform.parent
    local w = bg and bg:GetComponent(SPR)
    if w == nil then return end
    local n = need(label, out or label.text)
    local W, two = math.ceil(n) + 4, false
    if W > 400 then W, two = math.ceil(n / 2) + 30, true end
    W = math.max(W, 100)
    if label.overflowMethod ~= OV.ResizeHeight then label.overflowMethod = OV.ResizeHeight end
    if label.width ~= W then label.width = W end
    local bw = W + 45
    if w.width ~= bw then w.width = bw end
    -- (bubh1210, user 10/12 iPhone 1.80: "Khiêu chiến nhận nhiều EXP…" box a line too tall, text at its top) the box
    -- follows the label's real height (+28 = the game's fBorder, as the Chinese 36 -> 64), the text is centred in it
    -- (-3 like the game) and the arrow / close button follow the box edges.
    local bh = math.max(46, label.height + 28)
    if w.height ~= bh then w.height = bh end
    local lp = label.transform.localPosition
    if math.abs(lp.y + 3) > 0.5 then label.transform.localPosition = UE.Vector3(lp.x, -3, lp.z) end
    local cb = bg:Find('CloseBtn')
    if cb then
        local p, x, y = cb.localPosition, bw / 2 - 13, bh / 2 - 13
        if math.abs(p.x - x) > 0.5 or math.abs(p.y - y) > 0.5 then cb.localPosition = UE.Vector3(x, y, p.z) end
    end
    local grp = bg.parent; local root = grp and grp.parent
    local kb = root and root:GetComponent(typeof(CS.UIKHBubble))
    local ar = kb and kb.arrow
    if ar then
        local ap, ay = ar.transform.localPosition, -(bh / 2) - 7
        if math.abs(ap.y - ay) > 0.5 then ar.transform.localPosition = UE.Vector3(ap.x, ay, ap.z) end
    end
end
FIX.bubbleTip = {post = function(label, zh, out, tr)
    M.bubbleFit(label, out)
    M.watch[K(label)] = {kind = 'bubble', label = label}
    return out
end}
-- (rv1116) reward popup 声望 (Rep, ClampContent 48 px centred): "Danh vọng" lost its start under the icon; grow to the right
M.repX = M.repX or {}
FIX.repGrow = {post = function(label, zh, out, tr)
    local t, id = label.transform, K(label)
    local lp, v = t.localPosition, M.repX[K(label)]
    local base = (v and math.abs(lp.x - v[2]) < 0.5) and v[1] or lp.x
    local w0 = (v and v[3]) or label.width
    label.overflowMethod = OV.ResizeFreely
    local d = math.max(0, (need(label, out) - w0) / 2)
    t.localPosition = UE.Vector3(base + d, lp.y, lp.z)
    M.repX[id] = {base, base + d, w0}
    -- the count (a sibling under Container) sat right after the 48 px box: push it by the same growth
    local par = t.parent
    for i = 0, par.childCount - 1 do
        local c = par:GetChild(i)
        if c ~= t then
            local ck, cp = 'rep' .. K(c), c.localPosition
            local cv = M.repX[ck]
            local cb = (cv and math.abs(cp.x - cv[2]) < 0.5) and cv[1] or cp.x
            if cb > base then c.localPosition = UE.Vector3(cb + 2 * d, cp.y, cp.z) end
            M.repX[ck] = {cb, cb + 2 * d}
        end
    end
    return out
end}
FIX.notice = {post = function(label, zh, out, tr)
    local id = K(label)
    M.marquee[id] = nil
    label.overflowMethod = OV.ResizeFreely
    local W, n = 560, need(label, out)
    if n > W then
        local k = math.max(0.8, W / n)
        M.fs0[id] = M.fs0[id] or label.fontSize
        label.fontSize = math.floor(M.fs0[id] * k)
    end
    -- (the first line starts where the second does: ko's started 90 px further right)
    local t = label.transform
    local d2 = label.name == 'des1' and t.parent:Find('des2')
    if d2 and d2.gameObject.activeSelf then
        local lp, q = t.localPosition, d2.localPosition
        if math.abs(lp.x - q.x) > 1 then t.localPosition = UE.Vector3(q.x, lp.y, lp.z) end
    end
    return out
end}
-- (12) th2: the leaderboard's 我的战力: / 我的排名: (MyScore / MyRank, ResizeFreely) and their values, placed by the
-- Chinese width: "Lực chiến của tôi:" ran over "10K" ("OK"). The value label beside it (its sibling or child, digits
-- only) starts 0.3 em after the caption's end.
-- 2026-11-01 (label-value-1101): FIX.myRow is the same move for the caption/value rows of M.MYROW (a caption whose
-- translation stays longer than the Chinese even shortened): only a value on the caption's line moves, and it may hold
-- a count, a time or a rate ("[ffcc00]3/5[-]", "00:50", "50.3%", "+6").
local function myValPost(label, out, row)
    local t = label.transform
    local p = t.parent
    local n = need(label, out)
    local lp = t.localPosition
    local right = lp.x + (1 - label.pivotOffset.x) * n
    local function try(c, inT)
        local l = c ~= t and c.gameObject.activeSelf and c:GetComponent(typeof(L))
        local v = l and l.text or ''
        if row then
            v = gsub(gsub(v, '%[%x%x%x%x%x%x%]', ''), '%[%-%]', '')
            if not l or v ~= '' and (not find(v, '^[%w%.,%s%-/:%%%+]*%d[%w%.,%s%-/:%%%+]*$') or find(v, '%a%a%a%a')) then return end
            local y = inT and lp.y + c.localPosition.y or c.localPosition.y
            if math.abs(y - lp.y) > math.max(label.height, l.height) * 0.6 + 4 then return end
        elseif not l or c.name ~= 'winsLabel' and v ~= '' and (not find(v, '^[%w%.,%s%[%]%-]*%d[%w%.,%s%[%]%-]*$') or find(v, '%a%a%a')) then return end
        local s1 = spanIn(p, l)
        local q = c.localPosition
        if M.trace then
            local a0, a1 = spanIn(p, label)
            UE.Debug.Log(format('NarutoLang myVal %s %s s1=%.0f right=%.0f (px=%.2f x=%.0f n=%.0f span %.0f..%.0f)', label.name,
                l.text, s1, right, label.pivotOffset.x, lp.x, n, a0, a1))
        end
        if s1 > lp.x - (label.pivotOffset.x * label.width) and s1 < right + 4 then
            c.localPosition = UE.Vector3(q.x + right + label.fontSize * 0.3 - s1, q.y, q.z)
        end
    end
    for i = 0, p.childCount - 1 do try(p:GetChild(i)) end
    for i = 0, t.childCount - 1 do try(t:GetChild(i), true) end
    return nil
end
FIX.myVal = {post = function(label, zh, out, tr) return myValPost(label, out, false) end}
FIX.myRow = {post = function(label, zh, out, tr) return myValPost(label, out, true) end}
-- (bang1201, th: the 组织 info's level row read "3120/27324)") GuildLevelTitle's values, the level "3" and the
-- experience "(120/27324)", are two labels the game places by the Chinese digits' width; the pack font's wider "3"
-- covered the "(". The value labels on the caption's line keep 0.15 em between them, left to right.
-- (the game places the experience label again after this: M.xtick keeps the gap while the row is shown)
function M.rowGapFit(label)
    local t = label.transform
    local p = t.parent
    if p == nil then return end
    local lp = t.localPosition
    local _, capR = spanIn(p, label)
    local vals = {}
    local function add(c, y)
        local l = c ~= t and c.gameObject.activeSelf and c:GetComponent(typeof(L))
        if l and l.text ~= '' and math.abs(y) <= math.max(label.height, l.height) * 0.6 + 4 then
            local a, b = spanIn(p, l)
            if a >= capR - 4 then vals[#vals + 1] = {c = c, a = a, b = b} end
        end
    end
    for i = 0, p.childCount - 1 do local c = p:GetChild(i); add(c, c.localPosition.y - lp.y) end
    for i = 0, t.childCount - 1 do local c = t:GetChild(i); add(c, c.localPosition.y) end
    table.sort(vals, function(x, y) return x.a < y.a end)
    local gap = label.fontSize * 0.15
    for i = 2, #vals do
        local need = vals[i - 1].b + gap - vals[i].a
        if need > 0 then
            local q = vals[i].c.localPosition
            vals[i].c.localPosition = UE.Vector3(q.x + need, q.y, q.z)
            vals[i].a, vals[i].b = vals[i].a + need, vals[i].b + need
        end
    end
end
FIX.rowGap = {post = function(label, zh, out, tr)
    M.rowGapFit(label)
    M.watch[K(label)] = {kind = 'rowGap', label = label}
    return nil
end}
-- (13) th2: the leaderboard's left tabs sit at the screen's left edge ([u]本服排行[-] "Hạng máy chủ" lost its "H"): a
-- caption that would grow past the screen edge shrinks in the room between its pivot and the edge.
local function scrLeft(w, p)
    local cam = CS.NGUITools.FindCameraForLayer(w.gameObject.layer)
    if cam == nil then return nil end
    return p:InverseTransformPoint(cam:ViewportToWorldPoint(UE.Vector3(0, 0.5, 0))).x
end
M.scrLeft = scrLeft
-- (qa-fix-1101b, th login: the server slot zone_num (1区, a 72 px ShrinkContent box one line high) showed "เซิร์ฟ" over
-- "1". maxLineCount 1 did not help: NGUI's printed size was one line (68.5 x 20) and the mesh still two (Thai only,
-- "Sv 1" stayed on one line). It takes the short wording when the translation needs more than the box and the short
-- one keeps the number and fits: th "S1" (_short {0}区 = S{0}, like the server list's S40))
-- (17/11, user: "Server 1" in the middle of the left cell, every language) on the login screen the slot is the
-- whole cell left of the divider (choosepanel/Split): the full wording ("Server 1", "Máy chủ 1") centred there when
-- it fits, else the short one; elsewhere (the server list) the 72 px box as before.
local function zoneCell(label)
    local t = label.transform
    local cp = t.parent and t.parent.parent
    local sp = cp and cp.name == 'choosepanel' and cp:GetComponent(SPR)
    local sl = sp and cp:Find('Split')
    if sl == nil then return nil end
    local par = t.parent
    local a = par:InverseTransformPoint(sp.worldCorners[0]).x + label.fontSize * 0.5
    local b = par:InverseTransformPoint(sl.position).x - label.fontSize * 0.3
    if b - a < 40 then return nil end
    return a, b
end
-- (p871, 20/11: act 701 药草大冒险) the four herb names hang on narrow red tags (30x90, fs 18). sideways() turned them,
-- but the label keeps the game's vertical mode (letters stacked bottom-up) and the full name ran past the tag: the mode is
-- turned off, the line reads top-down in world space and holds the short wording inside the tag's own length (shrunk when still longer).
local HERB = {['常见药草'] = true, ['曼陀罗草'] = true, ['活力人参'] = true, ['大蔓藤'] = true}
FIX.herb = {post = function(label, zh, out, tr)
    local v = M.vert[K(label)]
    if v == nil then return nil end
    local s = shortOf(zh) or out
    -- (the prefab label has the game's own vertical mode, mIsVertical: it stacked the Latin letters bottom-up)
    pcall(function() if label.mIsVertical then label.mIsVertical = false; label:MarkAsChanged() end end)
    label.transform.rotation = UE.Quaternion.Euler(0, 0, -90)
    label.width = math.floor(math.max(v[4], 60))
    label.overflowMethod = CS.UILabel.Overflow.ShrinkContent
    M.marquee[K(label)] = nil
    return s
end}
-- (p871, 20/11) captions set right before an icon at a fixed place (1296 灵魂火种：, 1055 剩余锻造次数：): the full
-- translation ran under the icon, so these always take the short wording.
local SHORTZH = {['灵魂火种：'] = true, ['剩余锻造次数：'] = true}
-- (ev1120, 20/11: 1298 烬野孤行 reward cards, native KHScrollItemSkill(Clone)/LabelLb, 212 wide, fs18, ResizeHeight) a
-- translated skill description grew past the card's bottom edge: it keeps the 212x124 box the game itself gives the card
-- text (seen as ShrinkContent 212x124) and shrinks into it.
-- (lang1129, sheet lang2: the title list's condition line ran under the row's arrow, or scrolled out over the title
-- picture) Grid/TitleItem (N)/TitleInfo/Brief, ResizeFreely fs20, left edge just right of the picture, the arrow about
-- 360 further: a fixed 345 box from the same left edge, up to two lines, shrinking when even two are not enough.
-- (a later pass of the main layout widened the box again, 418-499: M.watch 'brief' keeps it every tick while shown)
M.briefLeft = M.briefLeft or {}
local function briefBox(label, left)
    whole(label, 320, PV.Left, left, label.transform.localPosition.y, 2)
    label.alignment = CS.NGUIText.Alignment.Left
    label.height = 46
end
-- (and the title picture, Icon beside it, shown at its own size: a translated picture wider than its cell (Tam Nhan
-- Huyen Thoai 218, Nada Absolut 211) ran over the condition text or lost its left letters at the list's clip; one wider
-- than ICONW is drawn smaller, its shape kept)
local ICONW = 186
local function briefIcon(w)
    local ic = w.icon
    if ic == nil then
        local p = w.label.transform.parent
        local t = p and (p:Find('Icon') or p.parent and (p.parent:Find('Icon') or p.parent:Find('TitleInfo/Icon')))
        ic = t and t:GetComponent(SPR) or false
        w.icon = ic
        if M.pathLog and ic then UE.Debug.Log('NarutoPath briefIcon ' .. ic.width .. 'x' .. ic.height) end
    end
    if not ic then return end
    -- (another title's picture set into the same cell while it still has the smaller box: its own size back first)
    local sn = ic.spriteName
    if w.sn ~= nil and sn ~= w.sn and ic.width == ICONW then pcall(function() ic:MakePixelPerfect() end) end
    w.sn = sn
    local iw, ih = ic.width, ic.height
    if iw > ICONW + 1 then
        ic.width = ICONW; ic.height = math.floor(ih * ICONW / iw + 0.5)
    end
end
function M.briefFit(w)
    pcall(briefIcon, w)
    local l = w.label
    if l.width ~= 320 or l.height ~= 46 or l.overflowMethod ~= OV.ShrinkContent or l.maxLineCount ~= 2
        or math.abs(l.transform.localPosition.x - w.left) > 0.5 or M.marquee[K(l)] then briefBox(l, w.left) end
end
-- tiphead1130 (sheet lang 30/11, th / id: the tip's title band stood empty, e.g. the ranked season tip): the game
-- places UIActivityTipView's title (OpenAniContainer/title) from its own measure; with the Thai / Indonesian title it
-- ended outside the frame (th: y 486 over a 556 px frame) or did not draw (id). In those languages the title moves to
-- the top of the paragraph (Scroll View/content), in the title's colour; vi / en keep the band.
-- (lang1130, sheet r080: the 超影特权 table's perk lines, 128x106 boxes of 4 lines, were shrunk to one tiny line in Thai)
-- Thai writes no spaces between words and NGUI breaks a line only at a space: the whole sentence is one word to it.
-- M.thaiWrap puts the line breaks itself: between letter groups (a consonant with its marks, a leading vowel with the
-- consonant after it), at a space, a colour tag or a listed word's start near the end of the line, never inside a
-- number or a Latin word, nor inside a [ffcc00] tag.
local function thCut(s)
    local out, i, n = {}, 1, #s
    while i <= n do
        local c = s:byte(i)
        local j = nil
        if c == 91 then
            local k = s:find(']', i, true)
            if k and k - i <= 9 and s:sub(i, k):match('^%[[%x%-/biusBIUS]*%]$') then j = k end
        end
        if j == nil then j = i + (c >= 240 and 3 or c >= 224 and 2 or c >= 192 and 1 or 0) end
        out[#out + 1] = s:sub(i, j)
        i = j + 1
    end
    return out
end
local function thMark(ch) -- (a mark, a following vowel, ๆ or closing punctuation: stays with the letter before it)
    return find(ch, '^\224\184[\176\177\178\179\180-\186]$') or find(ch, '^\224\185[\134-\142]$') or find(ch, '^[%.,!%?%)%%:;]$')
end
local function thLead(ch) return find(ch, '^\224\185[\128-\132]$') end
-- (word starts the wrap prefers: a break inside a word only when no listed word starts near the line's end)
M.THWORDS = {'ที่', 'ใช้', 'บ่อย', 'ล่วงหน้า', 'ทีม', 'เพิ่มเติม', 'เพิ่ม', 'พรีเมียม', 'ตั้ง', 'ค่า', 'รางวัล', 'พื้นฐาน', 'สิทธิ', 'พิเศษ', 'ซูเปอร์', 'คาเงะ', 'บริการ', 'ร้าน', 'ราคา', 'ทุก', 'ชิ้น', 'ส่วน', 'สิบ', 'ของ', 'จ่าย', 'ฟรี', 'ครั้ง', 'แรก', 'รีเฟรช', 'เอง', 'ภารกิจ', 'รวม', 'ขอพร', 'องค์กร', 'ศรัทธา', 'กรอบ', 'โปรไฟล์', 'เปิด', 'ระหว่าง', 'ผู้ช่วย', 'สบาย', 'หยุด', 'นับ', 'วัน', 'กวาดล้าง', 'เส้นทาง', 'ฝึกฝน', 'แดน', 'อุดมสมบูรณ์', 'ราเม็ง', 'พลังกาย', 'คูณ', 'สอง', 'นินจา', 'อัญเชิญ', 'คัมภีร์', 'แบน', 'เวลา', 'จำกัด', 'ซื้อ', 'ได้', 'รับ', 'ไอเทม', 'ตัว', 'ทั้งหมด'}
local function cat0(gs, a)
    local t = {}
    for q = a, math.min(#gs, a + 6) do t[#t + 1] = gs[q].s end
    return table.concat(t)
end
function M.thaiWrap(label, s, W)
    local gs, glue, prevSp = {}, false, false
    for _, ch in ipairs(thCut(s)) do
        local tag = #ch > 1 and ch:byte(1) == 91
        local close = tag and find(ch, '^%[[%-/]')
        local last = gs[#gs]
        local join = last ~= nil and (glue or close or thMark(ch) or #ch == 1 and find(ch, '%w') and find(last.s, '%w$'))
        if ch == ' ' then join = false end
        if join then
            last.s = last.s .. ch
        else
            gs[#gs + 1] = {s = ch, sp = ch == ' ', good = prevSp or tag and not close}
        end
        glue = thLead(ch) ~= nil or (tag and not close)
        prevSp = ch == ' '
    end
    for q = 2, #gs do
        if not gs[q].good then
            local rest = cat0(gs, q)
            for _, w in ipairs(M.THWORDS) do if rest:sub(1, #w) == w then gs[q].good = true; break end end
        end
    end
    local function cat(a, b)
        local t = {}
        for q = a, b do t[#t + 1] = gs[q].s end
        return table.concat(t)
    end
    local lines, st, k = {}, 1, 1
    while k <= #gs do
        if k > st and need(label, cat(st, k)) > W then
            local b = k
            for q = k, st + 1, -1 do
                if gs[q].good then
                    if need(label, cat(st, q - 1)) > W * 0.25 then b = q end
                    break
                end
            end
            lines[#lines + 1] = cat(st, b - 1)
            st = b
            while st <= #gs and gs[st].sp do st = st + 1 end
            k = st
        else
            k = k + 1
        end
    end
    if st <= #gs then lines[#lines + 1] = cat(st, #gs) end
    for q, l in ipairs(lines) do lines[q] = gsub(gsub(l, '^ +', ''), ' +$', '') end
    return table.concat(lines, string.char(10))
end
FIX.thWrap = {post = function(label, zh, out, tr)
    if M.code ~= 'th' or type(out) ~= 'string' then return out end
    local W = label.width - 6
    if need(label, out) <= W then return out end
    M.marquee[K(label)] = nil
    return M.thaiWrap(label, out, W)
end}
-- (lang1130, sheet r121/r113/r093: a narrow vertical label the game keeps re-sizing to one Chinese character's width
-- (the prep room's row tags RightGroup/Ninja|PsychicBeast|SecretScroll/Spr/Lb, the mission hall's TaskTypeName /
-- TaskRewardName columns) drew a Thai / Latin word a letter a line, scattered and overlapping) the word goes on a label
-- of our own (a 'NarutoText' child of the label's parent, centred on the label), one turned line shrunk to the
-- column's length; the game's label is left blank.
function M.turnOwn(label, tr, len, across, fs)
    if type(tr) ~= 'string' or tr == '' or find(tr, '[\228-\233]') then return nil end
    local host = label.transform.parent
    local o = host:Find('NarutoText')
    local lb = o and o:GetComponent(typeof(L))
    if lb == nil then
        local go = UE.GameObject('NarutoText') -- (the name the translation layer leaves alone)
        go.layer = label.gameObject.layer
        go.transform:SetParent(host, false)
        lb = go:AddComponent(typeof(L))
    end
    local tf = packFont('title')
    if tf ~= nil then lb.trueTypeFont = tf end
    lb.depth = label.depth + 1
    lb.color = label.color
    pcall(function() lb.effectStyle = CS.UILabel.Effect.Outline; lb.effectColor = label.effectColor end)
    local c = label.worldCorners
    lb.transform.position = UE.Vector3((c[0].x + c[2].x) / 2, (c[0].y + c[2].y) / 2, c[0].z)
    lb.transform.localEulerAngles = UE.Vector3(0, 0, -90)
    lb.pivot = CS.UIWidget.Pivot.Center
    lb.alignment = CS.NGUIText.Alignment.Center
    lb.overflowMethod = OV.ShrinkContent
    lb.maxLineCount = 1
    lb.width, lb.height = len, across
    lb.fontSize = fs
    M.ticking = true; lb.text = gsub(tr, '%s*\n%s*', ' '); M.ticking = false
    lb.gameObject:SetActive(true)
    M.marquee[K(label)] = nil
    return ' '
end
FIX.rgTag = {pre = function(label, zh, tr) return M.turnOwn(label, tr, 80, 30, 20) end}
-- lang1201 (sheet lang3 r30, every language: 忍话剧 room tabs DramaRoomTabCtr TitleText_1/2 = dungeonName, a one-character
-- wide vertical label, showed "S e a" / "F i" a letter a line) the name goes on our own turned line along the tab.
FIX.dramaTab = {pre = function(label, zh, tr)
    if label.width > 60 then return nil end
    if label.name ~= 'Hint' then return M.turnOwn(label, tr, math.max(110, math.min(label.height, 170)), 34, 20) end
    -- dramatab1204 (user 04/12: 忍话剧 stage tabs DramaTab/Animation/Spritebg|Spriteicon/GameObject/Hint, 27x131, showed the
    -- name a letter a line, read bottom-up and cut by the screen's top): each Hint gets its own turned line as a child (so
    -- it shows and hides with that Hint), turned in world space (reads top-down), on two lines inside the part of the tab
    -- below the screen's top.
    -- (the stage name comes first, then the prefab's placeholder 打字就行打字 is set again on the same Hint: keep the name)
    M.dtab = M.dtab or {}
    if zh == '打字就行打字' then
        if M.dtab[K(label)] == nil then return nil end
        tr = M.dtab[K(label)]
    end
    if type(tr) ~= 'string' or tr == '' or find(tr, '[\228-\233]') then return nil end
    M.dtab[K(label)] = tr
    local ok, r = pcall(function()
        local o = label.transform:Find('NarutoText')
        local lb = o and o:GetComponent(typeof(L))
        if lb == nil then
            local go = UE.GameObject('NarutoText')
            go.layer = label.gameObject.layer
            go.transform:SetParent(label.transform, false)
            lb = go:AddComponent(typeof(L))
        end
        local tf = packFont('title')
        if tf ~= nil then lb.trueTypeFont = tf end
        lb.depth = label.depth + 1
        lb.color = label.color
        pcall(function() lb.effectStyle = CS.UILabel.Effect.Outline; lb.effectColor = label.effectColor end)
        -- (laid out in the Hint's own space, so it follows the tab when the list slides or the picked tab grows)
        local c = label.localCorners
        -- (the picked tab's Spriteicon/GameObject/Hint sits up to ~190 px left of its tab: take the frame of the same
        -- tab's Animation/Spritebg/Hint instead)
        if label.transform.parent.parent.name == 'Spriteicon' then
            local t = label.transform.parent.parent.parent
            for _ = 1, 4 do
                if t == nil then break end
                local h = t:Find('Animation/Spritebg/Hint') or t:Find('Spritebg/Hint')
                local hl = h and h:GetComponent(typeof(L))
                if hl ~= nil then
                    local w = hl.worldCorners
                    c = {[0] = label.transform:InverseTransformPoint(w[0]), [2] = label.transform:InverseTransformPoint(w[2])}
                    break
                end
                t = t.parent
            end
        end
        local x1, x2 = math.min(c[0].x, c[2].x), math.max(c[0].x, c[2].x)
        local y1, y2 = math.min(c[0].y, c[2].y), math.max(c[0].y, c[2].y)
        local cam = CS.NGUITools.FindCameraForLayer(label.gameObject.layer)
        local wt = cam:ViewportToWorldPoint(UE.Vector3(0.5, 1, 0))
        local top = label.transform:InverseTransformPoint(wt).y
        local hi = math.min(y2, top - 8)
        local lo = y1 - 45 -- (the tab's sprite reaches ~50 px under the label, its tip excluded)
        lb.transform.localRotation = UE.Quaternion.Euler(0, 0, -90)
        lb.transform.localPosition = UE.Vector3((x1 + x2) / 2, (lo + hi) / 2, 0)
        lb.transform.localScale = UE.Vector3.one
        lb.pivot = CS.UIWidget.Pivot.Center
        lb.alignment = CS.NGUIText.Alignment.Center
        lb.overflowMethod = OV.ShrinkContent
        lb.width = math.max(60, math.floor(hi - lo) - 6)
        lb.height = 50; lb.maxLineCount = 2; lb.spacingY = 0 -- (two lines across the tab: the visible part is short)
        lb.fontSize = 20
        M.ticking = true; lb.text = gsub(tr, '%s*\n%s*', ' '); M.ticking = false
        lb.gameObject:SetActive(true)
        M.marquee[K(label)] = nil
        return ' '
    end)
    if ok then return r end
    return nil
end}
-- (lang1130, sheet r121: the prep room's left tabs (TabPreset / TabNinja / ... Container/Normal|Selected/Lb, 98 px)
-- showed "ทีมล่วงห" cut and "นินจาที่ใช้บ่อย" shrunk small) Thai goes on two lines over the tab's height.
FIX.thTab = {post = function(label, zh, out, tr)
    local p3 = label.transform.parent.parent.parent
    local v = out or tr
    if M.code ~= 'th' or type(v) ~= 'string' or p3 == nil or not find(p3.name, '^Tab') then return out end
    -- (the tab list clips its first 10 px: the box is kept off that edge)
    M.marquee[K(label)] = nil
    label.overflowMethod = OV.ShrinkContent
    label.width, label.height = 86, 56
    label.maxLineCount = 2
    label.fontSize = 21
    label.spacingY = 6 -- (the second line's tone marks were lost under the first line)
    if need(label, v) <= 84 then return v end
    return M.thaiWrap(label, v, 84)
end}
-- (lang1130, sheet r093: the mission hall's turned columns (TaskTypeName / TaskRewardName TaskNameLabel, 20x78 / 22x108
-- in Chinese) ran "ควบคุมจักระ" / "รางวัลภารกิจ" past their 40x92 tags into the next row) the word fits the tag: the box
-- the tag's length, the size set here (NGUI does not shrink a Thai word with no space).
FIX.taskCol = {post = function(label, zh, out, tr)
    local v = out or tr
    if type(v) ~= 'string' or label.transform.localEulerAngles.z == 0 then return out end
    -- (centred on the tag: the turned type column sat off its tag's top)
    local bg = label.transform.parent:Find('TaskTypeNameBg')
    if bg ~= nil then
        local bp, lp = bg.localPosition, label.transform.localPosition
        whole(label, 84, PV.Center, bp.x, bp.y)
    else
        whole(label, 84)
    end
    label.alignment = CS.NGUIText.Alignment.Center
    label.maxLineCount = 1
    local id = K(label)
    M.pvpFs = M.pvpFs or {}
    M.pvpFs[id] = M.pvpFs[id] or label.fontSize
    label.fontSize = M.pvpFs[id]
    local n = need(label, v)
    if n > 82 then label.fontSize = math.max(12, math.floor(label.fontSize * 82 / n)) end
    return out
end}
-- lang1201 (sheet lang3 r74, every language): ChestRewardView's title ("Thưởng") is anchored to the top of SpriteBG; the
-- prefab frame is 490 px high, the game shrinks it to the rewards (140 px) after the title was placed and the anchor is
-- not run again, so the title stood 213 px up at the top of the screen. For 3 s after its text is set the title's
-- anchor (OnUpdate, 143 px over the frame's top) is switched to OnStart and the title set 32 px inside the frame's top.
FIX.chestTitle = {post = function(label, zh, out, tr)
    M.watch[K(label) .. '#chestT'] = {kind = 'chestT', label = label, t = UE.Time.unscaledTime} -- (own key: the title font watch reuses K(label))
    return out
end}
-- lang1201 (sheet lang3 r118, th): GuildPrayView's "上周密令：" / "本周密令：" labels carry their count as a child label
-- (Label/Label, weekLabel/Label) at a fixed x for the 5 Chinese characters; "สัปดาห์ก่อน:" ran under its count. For 2 s
-- after the text is set the count follows the printed text (6 px after it), never left of where the game put it.
-- (lang1201, lang3 r118: guild prayer buttons bottomGroup/*ForgeBtn/Sprite/Label, the cost icon at their left; the tribute one is
-- clamp-content 108 px and the Thai was cut at both ends) the short wording when the full one does not fit the box.
FIX.prayShort = {post = function(label, zh, out, tr)
    local W = home(label)[3]
    local sh = shortOf(zh)
    if W ~= nil and sh ~= nil and type(out) == 'string' and need(label, out) > W and need(label, sh) < need(label, out) then return sh end
    return out
end}
FIX.prayVal = {post = function(label, zh, out, tr)
    M.watch[K(label) .. '#prayV'] = {kind = 'prayV', label = label, t = UE.Time.unscaledTime}
    return out
end}
-- (tip1203: the title stays in its band for every language: W.tipFix places it after UIActivityTipView.showTipView)
local TIPHEAD = {}
FIX.tipHead = {post = function(label, zh, out, tr)
    if not TIPHEAD[M.tc or ''] or type(out) ~= 'string' or out == '' then return out end
    M.tipHeadText = out
    return ''
end}
FIX.tipBody = {post = function(label, zh, out, tr)
    local h = M.tipHeadText
    if not TIPHEAD[M.tc or ''] or h == nil or type(out) ~= 'string' or find(out, h, 1, true) then return out end
    return '[ffcc00]' .. h .. '[-]' .. string.char(10) .. out
end}
-- pvptip1130 (sheet lang 30/11: the ranked 赛季信息 rules list, th): a rule longer than its 641 px row shrank centred
-- ("5." indented) or scrolled ("6." lost its first characters). One line, left-aligned, shrinking in the row.
FIX.pvpTip = {post = function(label, zh, out, tr)
    local lp = label.transform.localPosition
    if label.pivotOffset.x > 0.01 then return out end
    -- (the row is 641 px; a ResizeFreely label is set at 6 px, or grown past the row; the list's clip ends ~40 px before the row: 600)
    whole(label, 600, PV.Left, lp.x, lp.y, 1)
    -- (a Thai line with no space in its long part was not shrunk by NGUI and ran past the clip: the size is set here;
    -- the list reuses its rows, so from the row's own first size each time)
    local id = K(label)
    M.pvpFs = M.pvpFs or {}
    M.pvpFs[id] = M.pvpFs[id] or label.fontSize
    label.fontSize = M.pvpFs[id]
    local n = need(label, out)
    if n > 594 then label.fontSize = math.max(14, math.floor(label.fontSize * 594 / n)) end
    label.alignment = CS.NGUIText.Alignment.Left
    return out
end}
FIX.brief = {post = function(label, zh, out, tr)
    local id = K(label)
    local left = M.briefLeft[id]
    if left == nil then
        left = label.transform.localPosition.x - label.pivotOffset.x * label.width
        M.briefLeft[id] = left
    end
    briefBox(label, left)
    M.watch[id] = {kind = 'brief', label = label, left = left}
    return out
end}
FIX.khDesc = {post = function(label, zh, out, tr)
    label.overflowMethod = CS.UILabel.Overflow.ShrinkContent
    label.height = 124
    return out
end}
-- (ev1120e, user 20/11: the 招募 永夜逐光 tab's vertical name "Senju Tob rama" scrolled "Tobi" with room to spare) the
-- ninja name is split over three stacked cells (CenterContainer/NinjaInfo/nameLabel/nameLabel1..3: 千手 / 扉 / 间, the
-- last two 41-56 x 40-45): "Tobi" ran in the 扉 cell. The second cell takes the joined given name ("Tobi" .. "rama")
-- over the span of both cells (centred, shrunk when longer), the third cell is drawn empty.
M.split2 = {}
local function splitCells(t)
    local p = t.parent
    if p == nil or p.name ~= 'nameLabel' then return nil end
    return p:Find('nameLabel2'), p:Find('nameLabel3'), p
end
FIX.split2 = {post = function(label, zh, out, tr)
    local _, b = splitCells(label.transform)
    if b == nil then return nil end
    M.split2[K(label)] = out
    return out
end}
FIX.split3 = {pre = function(label, zh, tr)
    local a, b, p = splitCells(label.transform)
    local l2 = a and a:GetComponent(typeof(L))
    local first = l2 and M.split2[K(l2)]
    if first == nil or tr == nil or not a.gameObject.activeInHierarchy then return nil end
    M.split2[K(l2)] = nil
    local lo, hi, xs, n = 1e9, -1e9, 0, 0
    for _, w in ipairs({l2, label}) do
        local c = w.worldCorners
        for i = 0, 3 do
            local q = p:InverseTransformPoint(c[i])
            if q.y < lo then lo = q.y end
            if q.y > hi then hi = q.y end
            if w == l2 then xs = xs + q.x; n = n + 1 end
        end
    end
    if hi - lo < label.fontSize then return nil end
    l2.text = first .. tr
    whole(l2, hi - lo, PV.Center, xs / n, (hi + lo) / 2)
    l2.alignment = CS.NGUIText.Alignment.Center
    return ''
end, post = function() end}
FIX.short = {post = function(label, zh, out, tr) return shortOf(zh) end} -- (after the layout: pack font, ResizeFreely)
-- diag1217: one line to the server log (client-error "lang <code> diag <text>"), each text once per 60 s; for screens only
-- seen on iOS (no logcat there). Needs the login session.
M.diagSeen = M.diagSeen or {}
function M.diag(text)
    pcall(UE.Debug.Log, 'NarutoDiag ' .. tostring(text))
    pcall(function()
        local st = NARUTO_LOCAL_LOGIN
        local now = UE.Time.unscaledTime
        if NARUTO_SERVER_URL == nil or st == nil or not st.sessionToken or (M.diagSeen[text] or -1e9) > now - 60 then return end
        M.diagSeen[text] = now
        local r = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. '/local-game/client-error', 'POST')
        r.uploadHandler = UE.Networking.UploadHandlerRaw(CS.System.Text.Encoding.UTF8:GetBytes('lang ' .. tostring(M.code) .. ' diag ' .. tostring(text)))
        r:SetRequestHeader('Content-Type', 'text/plain')
        r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(st.sessionToken))
        r.timeout = 15
        r:SendWebRequest()
    end)
end
-- bptab1217 (owner 17/12, iOS: the 忍法帖 left tab "周活跃" showed "Năng độNăng động tuần"): the short wording where the pack
-- has one (vi "Năng động", th, id), no scrolling copy, the box as wide as the text; the label's layout goes to the log once.
FIX.weekAct = {post = function(label, zh, out, tr)
    pcall(function()
        local t = label.transform
        local p = t.parent; local g = p and p.parent; local gg = g and g.parent
        local sib = {}
        if p then for i = 0, p.childCount - 1 do local c = p:GetChild(i); local l = c:GetComponent(typeof(CS.UILabel))
            sib[#sib + 1] = c.name .. (c.gameObject.activeSelf and '+' or '-') .. (l and ('"' .. tostring(l.text) .. '"' .. l.width) or '') end end
        local lp = t.localPosition
        M.diag(string.format('weekAct %s/%s/%s/%s w=%d h=%d fs=%d ov=%s piv=%s x=%.0f marq=%s out=%s sib=%s', gg and gg.name or '', g and g.name or '',
            p and p.name or '', label.name, label.width, label.height, label.fontSize, tostring(label.overflowMethod), tostring(label.pivot),
            lp.x, tostring(M.marquee[K(label)] ~= nil), tostring(out), table.concat(sib, ',')))
    end)
    local s = shortOf(zh)
    if s == nil then return out end
    M.marquee[K(label)] = nil
    label.overflowMethod = CS.UILabel.Overflow.ResizeFreely
    return s
end}
FIX.oneLine = {pre = function(label, zh, tr)
    local ok, a = pcall(zoneCell, label)
    if ok and a then return nil end -- (the login cell: post)
    if not tr or need(label, tr) <= label.width then return nil end
    local s = shortOf(zh)
    if s and find(s, '%d') and need(label, s) <= label.width then
        pcall(function() label.maxLineCount = 1 end)
        return s
    end
end, post = function(label, zh, out, tr)
    local ok, a, b = pcall(zoneCell, label)
    if not (ok and a) then return nil end
    local W = math.floor(b - a)
    -- (the layout may already have picked the short wording for the 72 px box: the full one when it fits the cell)
    local s = (type(tr) == 'string' and tr ~= '') and tr or out
    if need(label, s) > W then
        local sh = shortOf(zh)
        if sh and find(sh, '%d') then s = sh end
    end
    -- (Thai "เซิร์ฟ 1" broke at its space into two lines, as in qa-fix-1101b: a no-break space)
    if find(s, '\224\184') then s = gsub(s, ' ', '\194\160') end
    M.marquee[K(label)] = nil
    pcall(function() label.maxLineCount = 1 end)
    label.overflowMethod = OV.ShrinkContent
    if label.width ~= W then label.width = W end
    pcall(function() label.alignment = CS.NGUIText.Alignment.Center end)
    -- (the left edge for the label's own pivot: TopLeft in the prefab)
    local t = label.transform
    local lp = t.localPosition
    t.localPosition = UE.Vector3(math.floor(a + label.pivotOffset.x * W + 0.5), lp.y, lp.z)
    return s
end}
-- (qa-1102f) 团本 成员 "Thêm người" menu: OpMatching/scale/LblMatching (ResizeFreely, centre pivot) sits ~25 px left of the
-- middle of its button sprite, where the 4-character Chinese still looked centred; the short "Hủy ghép" read off to the
-- left of its button while "Mời bạn bè" / "Mời WeChat" are centred. Centred on the button (scale/Sprite), y kept.
FIX.btnMid = {post = function(label, zh, out, tr)
    local t = label.transform
    local b = t.parent:Find('Sprite')
    local sp = b and b:GetComponent(SPR)
    if sp == nil then return nil end
    local s1, s2 = spanIn(t.parent, sp)
    local lp = t.localPosition
    t.localPosition = UE.Vector3(math.floor((s1 + s2) / 2 + (label.pivotOffset.x - 0.5) * label.width + 0.5), lp.y, lp.z)
    return nil
end}
-- (qa-1102f) 团本 member cards (NWTeamInfoViewListItemN/MemberContainer): the CP label (zhanli, "CP[FF7700]240964",
-- ResizeFreely, centred) was now and then placed with its left edge where the level label (level, "[FFCC00]Lv.110")
-- starts, covering the number ("Lv." then CP). When it would overlap, it starts 0.4 em after the level label instead.
FIX.memberCp = {post = function(label, zh, out, tr)
    local t = label.transform
    local lv = t.parent:Find('level')
    local l = lv and lv.gameObject.activeSelf and lv:GetComponent(typeof(CS.UILabel))
    if not l then return nil end
    local _ = l.printedSize
    local _, right = spanIn(t.parent, l)
    local w = math.ceil(need(label, out))
    local lp = t.localPosition
    local min = right + label.fontSize * 0.4
    if lp.x - label.pivotOffset.x * w >= min then return nil end
    t.localPosition = UE.Vector3(math.floor(min + label.pivotOffset.x * w + 0.5), lp.y, lp.z)
    return nil
end}
FIX.edge = {post = function(label, zh, out, tr)
    local t = label.transform
    local lo = scrLeft(label, t.parent)
    local px, lp = label.pivotOffset.x, t.localPosition
    if lo == nil or px < 0.01 or lp.x - px * need(label, out) >= lo + 3 then return nil end
    local W = (lp.x - lo - 3) / px
    if W < 8 then return nil end
    whole(label, W)
    return out
end}
local function navItem(t, n)
    for _ = 1, n do t = t and t.parent end
    return t ~= nil and find(t.name, '^ActCenterNavItem') ~= nil
end
-- (label-value-1101) caption name .. '|' .. zh -> FIX.myRow: captions whose value label sits right after the Chinese
-- caption and whose translation (shortened in the catalogue) still runs past it in some language.
M.MYROW = {
    ['MemberOnlineNumberDes|在线成员:'] = true, ['MemberOnlineNumTitle|在线成员:'] = true, -- guildmainview(v2)
    ['ApprenticOnlineNumberDes|在线学员:'] = true, ['ApprenticOnlineNumTitle|在线学员:'] = true,
    ['MemberCountTitle|成员：'] = true, ['ApprenticeCountTtile|学员：'] = true, -- guildmainviewv2
    ['weekLabel|本周密令：'] = true, -- guildprayview
    ['TipsLb2|本周洗炼:'] = true, -- ninjaweaponpolishview
    ['LblWin (1)|胜率：'] = true, -- pvprealtimebattleui(_arenamulti)
    ['wenzi2|胜率:'] = true, -- anbupvpbestskillrankitem
    ['LblMyTip2|[ffcc00]胜率:[-]'] = true, -- matchrankview / slingmatchrankview
    ['RatingScoreCon|试炼评分：'] = true, -- roguelike4mainmapview
    ['titel|难度：'] = true, ['titel|层数：'] = true, -- roguelike4infinitbattleresultview
    ['Label|能力:'] = true, ['Label|首领:'] = true, -- roguelike3/4archivesview
    ['LblMoney|解锁:'] = true, ['LblMoney|剩余：'] = true, -- roguelike2/3shopview
    ['Name1Lb|财富:'] = true, ['Name2Lb|体能:'] = true, -- act_1282_configuration
    ['LabelLeftCountDes|剩余次数：'] = true, -- levelselectmainplot
}
-- (qa-fix-1101) Ninja Pass "EXP:" (ExpBg, battlepassmainviewv2(s1), right pivot, the value starts at its end): the
-- Chinese full-width colon left a gap, "EXP:" put its ":" on the value's "0". Fixed in the catalogue: "EXP: " (a
-- trailing space, 2-ranked-01), not here.
-- (17/11, user: the login row now and then read "WeChat S40 | Ha ha ha") prefab placeholder texts, shown until the
-- game fills the real value (server row before the list arrives, sample player names in the championship / friend
-- views): drawn empty instead of translated.
M.PH = {['哈哈哈'] = 'zone_name', ['微信'] = 'zone_platform', ['QQ'] = 'zone_platform', ['40区'] = 'zone_num',
    ['可爱的小团团'] = true, ['[ios 999区]'] = true, ['玩家的名字啊'] = true, ['英俊潇洒波比'] = true,
    ['(哈哈哈哈哈哈...)'] = true, ['(酱酱好特么烦...)'] = true}
FIX.blank = {pre = function() return '' end, post = function() end}
-- (guidetip1209, iPhone r12: the novice battle's yellow-framed hint, NewUserGuideTipsView/Container/Bg/Label, top-left
-- pivot, ResizeFreely, 24 px into Bg: the game sizes Bg to label.width + 44 after the text. The layout made the long
-- line a fixed box (room() stops at the 336 px Bg the game has not grown yet), so the frame and the drawn text disagreed
-- and "Thú triệu hồi và Bí kíp…" ran past the frame's right edge. The whole line stays ResizeFreely: the frame follows.)
-- ev1221: the event dialogue line (ActCommonDialogue, 947x82): short lines came in the condensed title face and long ones in
-- the body face, changing from line to line (and from card to card on the commission board); always the body face.
FIX.dlgLine = {post = function(label, zh, out)
    local f = packFont('body')
    if f and label.trueTypeFont ~= f then label.trueTypeFont = f end
    return out
end}
FIX.guideTip = {post = function(label, zh, out, tr)
    local s = type(tr) == 'string' and tr ~= '' and tr or out
    M.marquee[K(label)] = nil
    if M.restoreBox then M.restoreBox(label) end
    label.overflowMethod = CS.UILabel.Overflow.ResizeFreely
    return s
end}
-- (srv1117, user 17/11: the server-choice cards looked broken) a zone card's name column (ZoneItem zoneName*): the game
-- already writes one character per line; a Latin / Vietnamese server name is kept as the game laid it out (the column
-- treatment turned it sideways into a blob), the prefab's sample name 涡旋鸣人人 is drawn empty, a Chinese name goes on.
FIX.zoneName = {pre = function(label, zh)
    if zh == '涡旋鸣人人' then -- (a late pass for the sample name must not wipe the real name set since)
        local now = tostring(label.text or '')
        return (now ~= '' and now ~= zh) and now or ''
    end
    if zh == nil or find(zh, '[\228-\233][\128-\191][\128-\191]') then return nil end
    local id = K(label)
    local v = M.vert[id]
    if v then
        M.vert[id] = nil
        label.rawPivot = v[1]; label.transform.localEulerAngles = v[2]
        label.width = v[3]; label.height = v[4]; label.overflowMethod = v[5]
        if v[6] then label.transform.localPosition = v[6] end
    end
    return zh
end, post = function() end}
function M.fixOf(label, zh)
    local t, nm = label.transform, label.name
    -- (rv1116 debug: <persistentDataPath>/naruto-path.txt logs "NarutoPath grand/parent/name|zh w h fs")
    if M.pathLog == nil then local ok, on = pcall(CS.System.IO.File.Exists, UE.Application.persistentDataPath .. '/naruto-path.txt'); M.pathLog = ok and on or false end
    if M.pathLog then pcall(function() local p = t.parent; local g = p and p.parent
        UE.Debug.Log('NarutoPath ' .. (g and g.parent and g.parent.name or '') .. '/' .. (g and g.name or '') .. '/' .. (p and p.name or '') .. '/' .. nm .. '|' .. tostring(zh) .. ' ' .. label.width .. 'x' .. label.height .. ' fs' .. label.fontSize .. ' ov' .. tostring(label.overflowMethod)) end) end
    if zh == '平台好友' and nm == 'Label' then pcall(M.hidePlatTab, t) end -- (dot32 r111)
    if zh == '微信邀请' and nm == 'LblPingTaiInvite' then pcall(M.hideWxOp, t) end -- (dot33 r40)
    if zh == '忍者' and nm == 'NormalLabel' then pcall(M.teamNinjaOnly, t) end -- (dot33 r105)
    if nm == 'assistNameLabel' and zh == '无' then return FIX.assist end
    if nm == 'NewLb_10' and HERB[zh] then return FIX.herb end -- (p871: act 701 herb tags)
    if nm == 'LabelLb' and t.parent ~= nil and t.parent.name == 'KHScrollItemSkill(Clone)' then return FIX.khDesc end -- (ev1120: 1298 cards)
    if (nm == 'nameLabel2' or nm == 'nameLabel3') and t.parent ~= nil and t.parent.name == 'nameLabel' then return nm == 'nameLabel2' and FIX.split2 or FIX.split3 end -- (ev1120e)
    if SHORTZH[zh] and shortOf(zh) then return FIX.short end -- (p871)
    if zh == '周活跃' then return FIX.weekAct end -- (bptab1217)
    if cvText(zh) or find(nm, 'CV') and find(zh or '', '^%s*CV') then return FIX.cv end
    local ph = zh and M.PH[zh]
    if ph == true or ph == nm then return FIX.blank end
    if nm == 'zone_num' then return FIX.oneLine end
    if find(nm, '^zoneName') or find(nm, '^_zone_name') then return FIX.zoneName end
    if nm == 'desc' and underSystemTips(t) then return FIX.tipDesc end
    local p = t.parent
    if p == nil then return nil end
    local g = p.parent
    local pn, gn = p.name, g and g.name or ''
    if find(pn, '^ChampionItem') or find(gn, '^ChampionItem') then M.champPoke = true end -- (champpoll1206: wake the 锦标赛 row look)
    local f
    if (nm == 'Name' or nm == 'SkillName' or nm == 'SuffixName') and (pn == 'NoAssistNameObj' or pn == 'AssistNameObj') and gn == 'Container'
        and g.parent ~= nil and find(g.parent.name, '^SelectBattlePetItem') then f = FIX.petCell -- (đợt 3 #5: summon order list)
    elseif nm == 'NameLb' and gn == 'Content' and find(pn, '^KHScrollItem%(Clone%)') then f = FIX.fitWide -- (dot27 r237: "Chọn 1 Nhẫn cụ…" cut at the left)
    elseif nm == 'Lb_Name' and find(pn, '^Item%d') and find(gn, '^NinjaWeaponSaleMultipetItem') then f = FIX.fitFont -- (dot27 r237: 多选一 names ran under the tick box)
    elseif nm == 'nameLabel' and pn == 'Container' and gn == 'daoju' and g.parent ~= nil
        and (find(g.parent.name, '^chest%d') or find(g.parent.name, '^DrawCardResultItem')) then f = FIX.drawName -- (dot27 r172)
    elseif nm == 'Label' and find(pn, '^ChaoYinPrivilegeShopNewItem') then f = FIX.thWrap -- (lang1130)
    elseif nm == 'Lb' and (pn == 'Normal' or pn == 'Selected') and gn == 'Container' then f = FIX.thTab -- (lang1130)
    elseif nm == 'TaskNameLabel' and (pn == 'TaskRewardName' or pn == 'TaskTypeName') then f = FIX.taskCol -- (lang1130)
    elseif nm == 'Lb' and pn == 'Spr' and (gn == 'Ninja' or gn == 'PsychicBeast' or gn == 'SecretScroll') then f = FIX.rgTag -- (lang1130)
    elseif nm == 'Label' and pn == 'Bg' and gn == 'Container' and g.parent ~= nil and find(g.parent.name, '^NewUserGuideTipsView') then
        f = FIX.guideTip -- (guidetip1209)
    elseif nm == 'titleLabel' and pn == 'point' and gn == 'Container' and g.parent ~= nil and find(g.parent.name, '^TaskPageCellItemV2') then
        f = FIX.guideTip -- (taskrow1210: "Hoạt năng:" whole, ResizeFreely; the row is laid out in M.tick)
    elseif (nm == 'Lb_des_dytxt' and pn == 'Duihua') or (nm == 'TaskTipsLb' and pn == 'Nor') then f = FIX.dlgLine -- (ev1221: + the commission cards)
    elseif nm == 'TitleText_1' or nm == 'TitleText_2' then f = FIX.dramaTab -- (lang1201)
    elseif nm == 'Hint' and ((pn == 'Spritebg' and gn == 'Animation') or (pn == 'GameObject' and gn == 'Spriteicon')) then f = FIX.dramaTab -- (dramatab1204: 忍话剧 stage tabs DramaTab/Animation/Spritebg|Spriteicon/GameObject/Hint, 27x131)
    elseif nm == 'title' and pn == 'OpenAniContainer' and gn == 'ShowContainer' then f = FIX.chestTitle -- (lang1201)
    elseif (nm == 'Label' or nm == 'weekLabel') and pn == 'LeftContainer' and gn == 'ContainerLTAni' then f = FIX.prayVal -- (lang1201)
    elseif nm == 'Label' and pn == 'Sprite' and gn ~= nil and gn:sub(-8) == 'ForgeBtn' then f = FIX.prayShort -- (lang1201)
    elseif nm == 'title' and pn == 'OpenAniContainer' and gn == 'OpenAniContainer' then f = FIX.tipHead -- (tiphead1130)
    elseif nm == 'content' and pn == 'Scroll View' and gn == 'OpenAniContainer' then f = FIX.tipBody
    elseif nm == 'label' and pn == 'PvPTipItem' then f = FIX.pvpTip -- (pvptip1130)
    elseif nm == 'Brief' and pn == 'TitleInfo' and find(gn, '^TitleItem') then f = FIX.brief -- (lang1129)
    elseif nm == 'Label' and pn == 'Container' and (gn == 'StrategyBtn' or gn == 'AwardBtn') and g.parent ~= nil and g.parent.name == 'Hole' then
        f = FIX.linkShort -- (qa-1102c: act 470 bottom links)
    elseif nm == 'Label' and pn == 'Container' and gn == 'XiangQingBtn' then
        f = FIX.linkShort -- (tag1122: 装扮大厅 card "[u]详情" link, room to its right: whole text, no scrolling)
    elseif nm == 'Lb' and (pn == 'Inactive' or pn == 'Active') and gn == 'Container' and g.parent ~= nil and find(g.parent.name, 'Tab$')
        and g.parent.parent ~= nil and g.parent.parent.name == 'ButtonContainer' then f = FIX.iconTab -- (qa-1102c: 装扮大厅 tabs)
    elseif nm == 'Label' and pn == 'Container' and (gn == 'ButtonAward' or gn == 'ButtonShop') then f = FIX.iconLink
    elseif nm == 'lbl' and pn == 'Container' and gn == 'Sell' then f = FIX.iconLink -- (qa-fix-1101k: accessory "Phân giải")
    elseif nm == 'Name' and pn == 'AccessoryItem' and gn == 'AccessoryDetail' then f = FIX.accName
    elseif nm == 'Name' and pn == 'Container' and gn and find(gn, '^CharmItemProto') then f = FIX.runeCell -- (rune1210)
    elseif nm == 'Name' and pn == 'ItemCon' and gn == 'Container' and g.parent ~= nil and find(g.parent.name, '^CharmSlot') then
        f = FIX.runeSlot -- (rune1210)
    elseif nm == 'ScoreLbl' and pn == 'ScaleGroup' and gn == 'ResonanceBtn' then f = FIX.mjName -- (rune1210: 符文共鸣 link)
    elseif nm == 'Name' and pn == 'Container' and gn ~= 'OpenAniContainer' and (gn and find(gn, '^Charm_Item') or find(zh or '', '符文', 1, true)) then f = FIX.runeName -- (qa1209)
    elseif nm == 'Name' and pn == 'Container' and gn == 'OpenAniContainer' and find(zh or '', '符文', 1, true) then f = FIX.runeTip -- (qa1209)
    elseif nm == 'ChapterLb2' and find(pn, '^LevelSelectRewardNotReceivedItem') then f = FIX.chapName -- (qa1209)
    elseif nm == 'LS' and pn == 'Container' and gn == 'OpenAniContainer' then f = FIX.sweepReg -- (qa1209: CharmInfoView "等级: I阶  战力: 6780")
    elseif nm == 'Shuliang' and pn == 'Container' and gn and find(gn, '^Charm_Item') then f = FIX.runeQty -- (qa1209)
    elseif nm == 'Name' and (label.fontSize == 18 or M.accFs and M.accFs[K(label)]) and underAccessory(label.transform) then f = FIX.accSlot -- (pk1206)
    elseif nm == 'Label' and pn == 'Lv' and gn == 'Info' and zh == '级' then f = FIX.artLv -- (d21b: 神器 level unit)
    elseif nm == 'DescT' and pn == 'DeviceApdaterR' and gn == 'Rightground' then f = FIX.descT
    elseif nm == 'Label' and pn == 'Tbg' and gn == 'ScaleContainer' and g.parent ~= nil and g.parent.name == 'ElementEntry_PVE' then f = FIX.boxShort
    elseif nm == 'PhaseNameLbl' and pn == 'PhaseGroup' then f = FIX.phaseName -- (rank1121: 赛季奖励 rows)
    elseif nm == 'TimeLable' and pn == 'InfoBtn' and gn == 'Hole' then f = FIX.bpTime -- (bptime1215)
    elseif nm == 'LabelLb' and pn == 'BottomGroup' and gn == 'Content' and g.parent ~= nil and g.parent.name == 'RightGroup' then f = FIX.bondName -- (bond1218: act 1339)
    elseif nm == 'Label' and pn == 'Container' and gn == 'DemoVideoBtn' then f = FIX.demoLb -- (ev1218b: act 1342)
    elseif nm == 'DeblockDesc' and (pn == 'DrawOneBtn' or pn == 'DrawTenBtn') and gn == 'OpenAniContainer' and g.parent ~= nil and g.parent.name == 'Act_1356_RewardPanel' then f = FIX.drawBtn -- (d36 r121)
    elseif nm == 'Label' and pn == 'Container' and (gn == 'TrainBtn' or gn == 'CombatBtn') and g.parent ~= nil and g.parent.name == 'ViewContainer' then f = FIX.chineseSpan -- (ev1218b: act 1342)
    elseif nm == 'GetLb' and pn == 'Container' and gn == 'UIPanel' and g.parent ~= nil and g.parent.name == 'PretendPanel' then f = FIX.pretendGet -- (ev1218b: act 994)
    elseif nm == 'TujingLabelLb' and pn == 'Sprite' and gn == 'Container' and g.parent ~= nil and g.parent.name == 'UIPanel' and g.parent.parent ~= nil and g.parent.parent.name == 'PretendPanel' then f = FIX.pretendWay -- (ev1218b: act 994)
    elseif nm == 'WaitTimeLabel' or nm == 'ExpectTimeLabel' then f = FIX.waitTime
    elseif nm == 'CountDown' and type(zh) == 'string' and find(zh, '^%d+秒$') then f = FIX.cdSeal -- (seal1206)
    elseif nm == 'EstimatedTimeLabel' and type(zh) == 'string' and find(zh, '^%d+秒$') and imageDigits(label) then f = FIX.cdSeal
    -- (skcd1213, user: "thường ngày chỉ hiện số … chổ 9 giây đó") the battle skill buttons' cooldown: the game writes "9秒" in a
    -- digits-only image font (no 秒 glyph), the original shows "9". Any "N秒" label in an image font keeps the number alone.
    elseif type(zh) == 'string' and find(zh, '^%d+秒$') and imageDigits(label) then f = FIX.cdSeal
    -- (cdl1214, NRT đợt 35 r57: "phần kỹ năng chỉ đếm bằng số không bỏ thêm chữ vào") the skill / attack buttons' countdown,
    -- SkillBtnRoot/SpellN|attack/ContainerScale/Cooldown Overlay/Cooldown Label, is in the game's dynamic font (FZYHJW): the
    -- practice field writes "7", a PvP match "8秒", which became "8 giây". The number alone, as the original shows.
    elseif nm == 'Cooldown Label' and type(zh) == 'string' and find(zh, '^[%d%.]+秒$') then f = FIX.cdNum
    -- (d16r3, sheet đợt 16 r3: the 匹配成功 popup's red diamond was empty, the original shows a big "8") ChallengeMatchConfirm's
    -- EstimatedTimeLabel is the same digits-only font as the ban screen's CountDown: the number alone, the game's font and box.
    -- The matching popup's "预计: 5秒" is an EstimatedTimeLabel too, in the text font: it keeps "5 giây" (imageDigits false).
    elseif nm == 'CountDown' or nm == 'EstimatedTimeLabel' then f = FIX.cdGrow -- (cd1204)
    elseif nm == 'Value2' and pn == 'Value1' and gn ~= nil and find(gn, '^Desc') then f = FIX.freeVal -- (ss1205)
    elseif nm == 'desc' and pn == 'Container' and gn == 'BGMSettingItem(Clone)2' then f = FIX.voiceName -- (voice1205)
    elseif nm == 'tip' and pn == 'sizeObj' and gn == 'BgObj' then f = FIX.fitHome -- (ui1205)
    elseif (nm == 'AutoSubscribe' and pn == 'DetailPanel1')
        or (nm == 'Label' and pn == 'Sprite' and gn == 'PropObj' and t.parent.parent.parent ~= nil and t.parent.parent.parent.name == 'DetailPanel1') then f = FIX.fitTo -- (ui1205)
    elseif (nm == 'NormalLb' and pn == 'SlicedSprite' or nm == 'SelectLb' and pn == 'HighLight') and gn ~= nil and find(gn, '^Tab%d') and t.parent.parent ~= nil and t.parent.parent.parent ~= nil and t.parent.parent.parent.name == 'grid' then f = FIX.tabFit -- (ui1205)
    elseif nm == 'SoundGuild' and pn == 'LeftGroup' then f = FIX.fitTo -- (ui1205)
    -- (duo1226) 忍术对战 双人模式: the result row's kill count "0秒", the friend row's 本区 ribbon, the 战报 window's only tab
    elseif nm == 'NumLb' and pn == 'Text' and type(zh) == 'string' and find(zh, '^%d+秒$') then f = FIX.cdNum
    elseif nm == 'ZoneSelfLbl' and pn == 'ZoneSelfSpr' then f = FIX.zoneSelf
    elseif type(zh) == 'string' and find(zh, '^最近战报') and (nm == 'NormalLb' or nm == 'SelectLb' or find(nm, '^One')) then f = FIX.duoRep
    elseif nm == 'NoFriendTip' then f = FIX.noFriendTip
    elseif (nm == 'NameLbl1' or nm == 'NameLbl2') and underRecord(t) then f = FIX.recName
    elseif (nm == 'NormalLabel' and pn == 'NormalSprite' or nm == 'SelectedLabel' and pn == 'SelectedSprite') and find(gn, '^Tab')
        and g.parent ~= nil and g.parent.name == 'Tabs' then f = FIX.tabCol
    elseif nm == 'Lb' and (pn == 'Normal' or pn == 'Selected') and gn == 'Container' and g.parent ~= nil
        and find(g.parent.name, '^Tab') and CTAB[g.parent.name] then f = FIX.ctab -- (ctab1119: 备战 left menu)
    elseif nm == 'Lb' and pn == 'Spr' and (gn == 'Ninja' or gn == 'PsychicBeast' or gn == 'SecretScroll') and g.parent ~= nil
        and g.parent.name == 'RightGroup' then f = FIX.rcol -- (rcol1118: 备战 preset row captions)
    elseif nm == 'NameLabel' and pn == 'Labels' and gn == 'Container' and g.parent ~= nil and g.parent.name == 'ItemHyperLink' then
        f = FIX.hyperName
    elseif nm == 'NOPASS' and pn == 'Container' and find(gn, '^PropGetItem') then f = FIX.nopass
    elseif nm == 'GetCoinLabel' and pn == 'GetCoin' then f = FIX.rebate
    elseif (nm == 'MyScore' or nm == 'MyRank') and (zh == '我的战力:' or zh == '我的排名:') then f = FIX.myVal
    elseif zh == '胜利:' and p:Find('winsLabel') then f = FIX.myVal -- (the ranked screen's "Wins:" over "8 Matches")
    elseif M.MYROW[nm .. '|' .. zh] then f = FIX.myRow
    elseif nm == 'GuildLevelTitle' and zh == '等级：' then f = FIX.rowGap -- (bang1201)
    elseif zh == '[u]本服排行[-]' or zh == '[u]个人排行[-]' then f = FIX.edge
    elseif (nm == 'des1' or nm == 'des2') and pn == 'left' then f = FIX.notice
    elseif nm == 'content2' and p:Find('content1') then f = FIX.tipTwo -- (tip1119: 经验获取 tip)
    elseif nm == 'SelectLb' and (pn == 'New' and gn == 'Selected' and navItem(t, 4) or pn == 'Selected' and navItem(t, 3)) then
        f = FIX.navTab
    elseif nm == 'Label' and (pn == 'Normal' and navItem(t, 3) or pn == 'New' and gn == 'Normal' and navItem(t, 4))
        or nm == 'subheading_Lb' and pn == 'New' and (gn == 'Normal' or gn == 'Selected') and navItem(t, 4) then
        f = FIX.navTab
    elseif (nm == 'Title' or nm == 'desc') and pn == 'Container' and find(gn, '^RecruitTab') then f = FIX.navTab
    elseif find(nm, '^SpecialLabl') and find(pn, '^SpecialPart') then f = FIX.part
    elseif nm == 'NewLb_9' and pn == 'Overdue' and gn == 'ClickContainer' then f = FIX.overdue
    elseif nm == 'VipLevel' and pn == 'container' and gn == 'btnVip (1)' then f = FIX.vip
    elseif nm == 'Label' and pn == 'namebg' and gn == 'Texture' then f = FIX.vipName
    elseif nm == 'Label' and pn == 'Sprite' and gn == 'BtnLeft' then f = FIX.vipPrev
    elseif nm == 'Label' and pn == 'Container' and gn == 'Rep' then f = FIX.repGrow
    elseif nm == 'Label' and pn == 'Tbg' and gn == 'ScaleContainer' then f = FIX.pveTip
    elseif nm == 'TipsLb' and (pn == 'Examine' or pn == 'Update') and gn == 'CentreContainer' then f = FIX.fixTips
    elseif nm == 'NameLb' and (pn == 'Examine' or pn == 'Update') and gn == 'CentreContainer' then f = FIX.fixName
    elseif nm == 'LblMjName' and pn == 'NameInfo' then f = FIX.mjName
    elseif CELLNAME[nm .. '|' .. pn] and (find(gn, '^AvatarHall') or find(gn, '^ResultSceneItem') or find(gn, '^StandbyPostureItem')
        or find(gn, '^EffectItem') or find(gn, '^MainSceneItem') or find(gn, '^WinUIEffectItem')) then f = FIX.cellName -- (tt1124)
    elseif nm == 'Name' and pn == 'Container' and gn == 'Btn' and g.parent ~= nil and find(g.parent.name, '^AvatarHallBattleCurtainItem') then
        f = FIX.cellName -- (tt1124: duel curtains)
    elseif nm == 'timeLbl' and pn == 'LabelContainer' and find(gn, '^SettingRightEmojiItem') then f = FIX.emojiTime -- (tt1124)
    elseif nm == 'AtkField' and pn == 'Detail' and gn == 'AdditionGroup' then f = FIX.addTitle
    elseif nm == 'Content' and pn == 'bg' and gn == 'group' and g.parent ~= nil and find(g.parent.name, '^BubbleTip') then
        f = FIX.bubbleTip
    elseif nm == 'TalentNameLbl' and pn == 'Self' and find(gn, '^TalentUnitA') then f = FIX.talent
    elseif (nm == 'NinjaName' or nm == 'NinjaNamLblskinLb' or nm == 'RwmbNameLblskinLb') and (pn == 'Name' or pn == 'Center') then
        f = FIX.ninjaName
    elseif nm == 'Lb' and find(pn, '^DuoTaskItem') then f = FIX.duoTab
    elseif nm == 'LblMatching' and pn == 'scale' and gn == 'OpMatching' then f = FIX.btnMid -- (qa-1102f)
    elseif nm == 'zhanli' and pn == 'MemberContainer' and find(gn, '^NWTeamInfoViewListItem') then f = FIX.memberCp -- (qa-1102f)
    end
    -- (the name column is turned by sideways(), which keeps its own state in M.vert: only its subtitle group moves back)
    if f == FIX.ninjaName then local grp = dotUnder(label); if grp then grp.localPosition = hpos(grp) end
    elseif f and f ~= FIX.assist and f ~= FIX.duoTab and f ~= FIX.vipName and f ~= FIX.vipPrev and f ~= FIX.repGrow then home(label); restore(label) end
    return f
end
local LEFTOF = {[1] = CS.UIWidget.Pivot.TopLeft, [4] = CS.UIWidget.Pivot.Left, [7] = CS.UIWidget.Pivot.BottomLeft}
local function path3(t)
    local p = t.parent
    local g = p and p.parent
    return (g and g.name or '') .. '/' .. (p and p.name or '') .. '/' .. t.name
end
-- (#1) chat channel tags ([世界] -> [Thế giới]): ChatItem measures each segment in its hidden "Calculate Label", which
-- keeps the Chinese (its string offsets), and gives the visible segment label that width (48 px for [世界]); the
-- translation scrolled in it ("hế giới]"). The tag label takes its text's width and the segments after it on its row
-- (labels, icons) move right by the difference (M.watch 'chat', next frames, once each: M.cmov).
local function chatTag(label, tr)
    local id, fs, t = K(label), label.fontSize, label.transform
    M.marquee[id] = nil
    local w0 = label.width
    local need = math.ceil((ems(tr) + 0.15) * fs)
    if need <= w0 then return nil end
    label.overflowMethod = CS.UILabel.Overflow.ClampContent
    label.width = need
    local lp, px = t.localPosition, label.pivotOffset.x
    local left = lp.x - px * w0
    if px > 0 then t.localPosition = UE.Vector3(left + px * need, lp.y, lp.z) end
    M.watch[id] = {kind = 'chat', label = label, t = UE.Time.unscaledTime, r0 = left + w0, d = need - w0, y = lp.y}
    return tr
end
-- A label on a button (a parent up to 2 levels with a BoxCollider / UIButton, and its sprite, or a sprite beside the
-- label under it, holding the label's pivot): the width its text may take inside that sprite, 0.3 em off each edge,
-- from the label's pivot. nil when it is not on one.
local BOXC, BTN, BSPR = typeof(UE.BoxCollider), typeof(CS.UIButton), typeof(CS.UISprite).BaseType
local function buttonRoom(label)
    local t = label.transform
    local p = t.parent
    for _ = 1, 2 do
        if p == nil then return nil end
        if p:GetComponent(BOXC) ~= nil or p:GetComponent(BTN) ~= nil then
            local sp = p:GetComponent(BSPR)
            if sp == nil then
                for i = 0, p.childCount - 1 do
                    local c = p:GetChild(i)
                    local s = c ~= t and c:GetComponent(BSPR)
                    if s ~= nil and s ~= false and s.width > label.fontSize * 2 then sp = s; break end
                end
            end
            if sp == nil then return nil end
            local c = sp.worldCorners
            local a1, a2, b1, b2 = 1e9, -1e9, 1e9, -1e9
            for k = 0, 3 do
                local q = t:InverseTransformPoint(c[k])
                a1, a2, b1, b2 = math.min(a1, q.x), math.max(a2, q.x), math.min(b1, q.y), math.max(b2, q.y)
            end
            if a1 > 0 or a2 < 0 or b1 > 0 or b2 < 0 then return nil end -- (a caption under an icon button)
            local m, pv = label.fontSize * 0.3, label.pivotOffset.x
            local l, r, x = a1 + m, a2 - m, 1e9
            if pv < 1 then x = math.min(x, r / (1 - pv)) end
            if pv > 0 then x = math.min(x, -l / pv) end
            return x < 1e8 and x or nil
        end
        p = p.parent
    end
end
-- (a scrolling label on a button: the whole text when it fits the button, slightly shrunk at most)
local function onButton(label, out)
    local br = buttonRoom(label)
    if br == nil or br <= label.width then return nil end
    local nd = need(label, out)
    if nd * 0.85 > br then return nil end
    whole(label, math.min(br, nd + 2))
    if M.trace then UE.Debug.Log(format('NarutoLang button %s w=%.0f need=%.0f', label.name, br, nd)) end
    return out
end
-- dot4 (15/11, sheet NRT đợt 4, img018: the 丰饶之间 quick-finish box scrolled "…n hoàn thành nhanh Phong Nhiêu…" in a
-- fixed 298 px ClampContent box (selectedDup) inside a 500 px wide popup; the toast "Thiếu nguyên liệu…" and the 巅峰对决
-- quote did the same): a scrolling one-line label inside a wide frame sprite (an ancestor's sprite up to 4 levels that
-- holds the label's middle) takes the frame's width less 1 em a side, centred on its own middle, and stops before any
-- other label on its row. When one line still does not hold it (85 % at most), two lines if the frame is tall enough.
local LBL = typeof(CS.UILabel)
local function onFrame(label, out)
    local t, fs = label.transform, label.fontSize
    local pv = label.pivotOffset
    local mid = t:TransformPoint(UE.Vector3((0.5 - pv.x) * label.width, (0.5 - pv.y) * label.height, 0))
    local p, best = t.parent, nil
    for _ = 1, 4 do
        if p == nil then break end
        for i = -1, p.childCount - 1 do
            local c = i < 0 and p or p:GetChild(i)
            local s = c ~= t and c:GetComponent(BSPR)
            if s ~= nil and s ~= false and s.alpha > 0.01 and s.width > label.width * 1.3 and s.height > fs * 1.6 then
                local cs = s.worldCorners
                local a1, a2, b1, b2 = 1e9, -1e9, 1e9, -1e9
                for k = 0, 3 do
                    local q = t:InverseTransformPoint(cs[k])
                    a1, a2, b1, b2 = math.min(a1, q.x), math.max(a2, q.x), math.min(b1, q.y), math.max(b2, q.y)
                end
                local m = t:InverseTransformPoint(mid)
                if a1 < m.x and a2 > m.x and b1 < m.y and b2 > m.y and (best == nil or a2 - a1 < best[2] - best[1]) then
                    best = {a1, a2, b1, b2, s}
                end
            end
        end
        if best then break end
        p = p.parent
    end
    if best == nil then return nil end
    local m = t:InverseTransformPoint(mid)
    local l, r = best[1] + fs, best[2] - fs
    -- other labels on the row (not this label's own copies) end the span
    local ok, labs = pcall(function() return best[5].transform.parent:GetComponentsInChildren(LBL) end)
    if ok and labs and labs.Length <= 60 then
        for i = 0, labs.Length - 1 do
            local o = labs[i]
            if o ~= label and not o.transform:IsChildOf(t) and not t:IsChildOf(o.transform) and o.alpha > 0.01
                and o.gameObject.activeInHierarchy and (o.text or '') ~= '' then
                local cs = o.worldCorners
                local a1, a2, b1, b2 = 1e9, -1e9, 1e9, -1e9
                for k = 0, 3 do
                    local q = t:InverseTransformPoint(cs[k])
                    a1, a2, b1, b2 = math.min(a1, q.x), math.max(a2, q.x), math.min(b1, q.y), math.max(b2, q.y)
                end
                local y1, y2 = m.y - label.height / 2, m.y + label.height / 2
                if math.min(b2, y2) - math.max(b1, y1) > label.height * 0.3 then
                    if a1 >= m.x then r = math.min(r, a1 - fs * 0.3) elseif a2 <= m.x then l = math.max(l, a2 + fs * 0.3) end
                end
            end
        end
    end
    local half = math.min(m.x - l, r - m.x)
    local W = math.floor(half * 2)
    local nd = need(label, out)
    if W <= label.width then return nil end
    local lp = t.localPosition
    local cx = lp.x + (0.5 - pv.x) * label.width
    local cy = lp.y + (0.5 - pv.y) * label.height
    if nd * MIN <= W then
        whole(label, math.min(W, nd + 2), PV.Center, cx, cy)
        label.alignment = CS.NGUIText.Alignment.Center
        if M.trace then UE.Debug.Log(format('NarutoLang frame %s w=%d need=%.0f', label.name, W, nd)) end
        return out
    end
    -- two lines: room above and below in the frame
    local lh = fs + label.spacingY
    if nd * MIN <= W * 1.9 and math.min(m.y - best[3], best[4] - m.y) >= lh * 1.1 then
        whole(label, W, PV.Center, cx, cy, 2)
        label.height = math.floor(lh * 2 + 2)
        label.alignment = CS.NGUIText.Alignment.Center
        if M.trace then UE.Debug.Log(format('NarutoLang frame2 %s w=%d need=%.0f', label.name, W, nd)) end
        return out
    end
end
-- (qa-fix-1101b: a turned column, sideways() in local-lang.lua, runs on at most 1.8x the Chinese column and then
-- scrolled: the Ninja Pass intro's "[ Akatsuki: Bắc Đẩu ]" under Kakuzu (晓·北, 3 characters) showed "katsuki: Bắc Đẩu"
-- mid-scroll. It takes the free span room() just measured along the column (M.span, the label's own space, up to the
-- next neighbour) when the whole text fits there, slightly shrunk at most.)
local function onColumn(label, out)
    local sp = M.span
    if sp == nil then return nil end
    local m, pv = label.fontSize * 0.3, label.pivotOffset.x
    local l, r, x = sp[1] + m, sp[2] - m, 1e9
    if pv < 1 then x = math.min(x, r / (1 - pv)) end
    if pv > 0 then x = math.min(x, -l / pv) end
    local nd = need(label, out)
    if x >= 1e8 or x <= label.width or nd * 0.85 > x then return nil end
    whole(label, math.min(x, nd + 2))
    if M.trace then UE.Debug.Log(format('NarutoLang column %s w=%.0f need=%.0f', label.name, x, nd)) end
    return out
end
function M.adj(label, zh, tr)
    local id, t, nm = K(label), label.transform, label.name
    local f = M.FS[zh]
    if f then
        M.fs0[id] = M.fs0[id] or label.fontSize
        label.fontSize = math.floor(M.fs0[id] * f + 0.5)
    elseif M.fs0[id] then
        label.fontSize = M.fs0[id]; M.fs0[id] = nil
    end
    if M.LEFTKEEP[nm] and M.LEFTKEEP[path3(t)] then
        -- (the pivot setter keeps the box where it is: the text then starts where the Chinese started)
        -- (and a quarter em further: the icon's edge lies 6 px over the Chinese's first character too)
        local np = LEFTOF[label.pivot:GetHashCode()]
        if np then
            label.pivot = np
            local lp = t.localPosition
            t.localPosition = UE.Vector3(lp.x + math.floor(label.fontSize * 0.25), lp.y, lp.z)
        end
    end
    local fix = M.fixOf(label, zh)
    if fix and fix.pre then local s = fix.pre(label, zh, tr); if s then return s end end
    local out = adjust0(label, zh, tr)
    -- (qa-fix-1101b, user: the ninja screen's yellow "Tăng sao" button scrolled "ăng sa" with room to spare: room()
    -- stops at neighbours (the fragments name next to it) and leaves out the button the label sits on)
    if out and M.marquee[id] then
        local ok, s = pcall(onButton, label, out)
        if not ok then warn('button room', s) elseif s then out = s end
        if ok and not s and M.vert[id] then
            ok, s = pcall(onColumn, label, out)
            if not ok then warn('column room', s) elseif s then out = s end
        end
        if ok and not s and not M.vert[id] and M.marquee[id] then
            ok, s = pcall(onFrame, label, out)
            if not ok then warn('frame room', s) elseif s then out = s end
        end
    end
    if fix and out then
        local ok, s = pcall(fix.post, label, zh, out, tr)
        if not ok then warn('fix ' .. nm, s) elseif s then out = s end
    end
    -- (17/11, user: Thai ninja screen showed no name) the ninja card's vertical name (Info/state0/NameLabel) is given its
    -- font back by the game after this hook (bitmapFont = nil also drops the pack font): it then drew nothing. M.xtick
    -- puts the pack font back while the label shows a translation.
    if out and nm == 'NameLabel' and (M.vert[id] or t.parent ~= nil and t.parent.name == 'state0') then
        local tf = label.trueTypeFont
        if tf ~= nil then M.watch[id] = {kind = 'vfont', label = label, font = tf} end
    end
    -- (shop1130, sheet r066: the shop's ninja cards, NinjaInfo/nameLabel, drew no Thai name: the game puts its brush
    -- bitmap font back, which has no Thai glyphs, and the label is left with no font) the pack title face is kept on it.
    if nm == 'nameLabel' and type(out or tr) == 'string' and t.parent ~= nil and t.parent.name == 'NinjaInfo' and not find(out or tr, '[\228-\233]') then
        local tf = label.trueTypeFont or packFont('title')
        if tf ~= nil then
            if label.trueTypeFont == nil then if label.bitmapFont ~= nil then label.bitmapFont = nil end; label.trueTypeFont = tf end
            M.watch[id] = {kind = 'vfont', label = label, font = tf}
        end
    end
    -- (lang1201, sheet lang r4, th: the adventure chapter's stage columns, LevelSelectDungeonItem/ContainerClickScale/Label,
    -- drew no Thai stage name: the brush bitmap font has no Thai glyphs and the label was left with no font. Only a label
    -- with no font at all gets the pack title face, so vi / en keep the brush font.)
    if nm == 'Label' and t.parent ~= nil and t.parent.name == 'ContainerClickScale' and t.parent.parent ~= nil
        and t.parent.parent.name == 'LevelSelectDungeonItem' and type(out or tr) == 'string' and not find(out or tr, '[\228-\233]') then
        local tf = packFont('title')
        if tf ~= nil then
            if label.trueTypeFont == nil and label.bitmapFont == nil then label.trueTypeFont = tf end
            M.watch[id .. '#lvf'] = {kind = 'vfont', label = label, font = tf}
        end
    end
    if out and (nm == 'Segment Lable' or nm == 'Segment Label') then
        local core = gsub(zh, '%[[%x%-/biusBIUS]*%]', '')
        if find(core, '^%[.+%]$') or find(core, '^【.+】$') then out = chatTag(label, out) or out end
    end
    -- 2026-11-16 (user, VIP reward list "Đồngx30000"): the game joins a name and its count as "<name>x<n>" (体力x50); a
    -- Latin name runs into the "x": a space goes before it ("Đồng x30000", "Magatama xanh lá Lv.5 x1")
    if type(out) == 'string' and type(zh) == 'string' and find(zh, 'x%d+$') and find(out, '[^%s]x%d+$') then
        out = gsub(out, '([^%s])x(%d+)$', '%1 x%2')
    end
    if out and M.AFTER[zh] then M.watch[id] = {kind = 'after', label = label} end
    if out and nm == 'ItemName' and t.parent and t.parent.name == 'StarItem' then M.watch[id] = {kind = 'frag', label = label} end
    return out
end
-- (qa-cv-hide-1101, en / pt / th ninja card: the fragments name StarGroup/StarItem/ItemName is placed by the game
-- right-aligned from its width (x = about 391 - width): a long name, or the 351 px box left by "Tenth Anniversary Naruto
-- And Sasuke Fragments", ran left over the ninja grid under the item icon ("Susanoo Kakashi Fragme"). It is kept at the
-- left edge the Chinese starts at (local x 40, right after the icon) while it shows; vi / zh names already start there.)
local FRAGX = 40
local function fragKeep(w)
    local l = w.label
    if not l.gameObject.activeInHierarchy then return end
    local t = l.transform
    local lp = t.localPosition
    local x = FRAGX + l.width * l.pivotOffset.x
    if math.abs(lp.x - x) > 1 then
        if M.trace then UE.Debug.Log(format('NarutoLang frag x=%.0f -> %.0f w=%d', lp.x, x, l.width)) end
        t.localPosition = UE.Vector3(x, lp.y, lp.z)
    end
end
local function chatShift(w)
    local label = w.label
    local t = label.transform
    local canvas = t.parent
    local item = canvas and canvas.parent
    -- (only inside one ChatItem: ChatItem/Label Canvas/<segments>, ChatItem/<Icon canvas>/<icons>)
    if item == nil or not find(canvas.name, 'Canvas') then return end
    local tid, cid0 = t:GetInstanceID(), canvas:GetInstanceID()
    local list = {}
    for i = 0, canvas.childCount - 1 do list[#list + 1] = canvas:GetChild(i) end
    for i = 0, item.childCount - 1 do
        local c = item:GetChild(i)
        if c:GetInstanceID() ~= cid0 and find(c.name, 'Canvas') then for j = 0, c.childCount - 1 do list[#list + 1] = c:GetChild(j) end end
    end
    local dv = canvas:TransformVector(UE.Vector3(w.d, 0, 0))
    local h = math.max(label.height * 0.75, 8)
    for _, c in ipairs(list) do
        local cid = c:GetInstanceID()
        if cid ~= tid and c.name ~= 'Calculate Label' and c.gameObject.activeSelf then
            local p = canvas:InverseTransformPoint(c.position)
            if p.x >= w.r0 - 2 and math.abs(p.y - w.y) < h and M.cmov[cid] ~= math.floor(p.x + 0.5) then
                c.position = c.position + dv
                M.cmov[cid] = math.floor(canvas:InverseTransformPoint(c.position).x + 0.5)
            end
        end
    end
end
local function after(w)
    local a = w.label
    if not a.gameObject.activeInHierarchy or a.text == '' then return end
    local t = a.transform
    local par, tid = t.parent, t:GetInstanceID()
    if par == nil then return end
    local lp, fs = t.localPosition, a.fontSize
    local al = lp.x - a.pivotOffset.x * a.width
    local ac = lp.y + (0.5 - a.pivotOffset.y) * a.height
    for i = 0, par.childCount - 1 do
        local c = par:GetChild(i)
        local b = c:GetInstanceID() ~= tid and c.gameObject.activeInHierarchy and c:GetComponent(typeof(L))
        if b and b.enabled and b.text ~= '' then
            local q = c.localPosition
            local bl = q.x - b.pivotOffset.x * b.width
            local br = bl + math.min(b.printedSize.x, b.width)
            local bc = q.y + (0.5 - b.pivotOffset.y) * b.height
            if bl <= al + 2 and br > al and math.abs(bc - ac) < math.max(a.height, b.height) * 0.6 then
                t.localPosition = UE.Vector3(lp.x + br + math.floor(fs * 0.3) - al, lp.y, lp.z)
                return
            end
        end
    end
end
-- 2026-10-31 (qa-fix-1031, regression): the login notice popup's atlases (NoticeInsideView_3 / _2, the 公告 title) come
-- from the APK's built-in Resources when the notice opens, after the loader's SWAP pass at boot, so the image pack's
-- English copy (bundles 967563945 / 311145194) was never used. The same swap, done once the atlas is loaded: the pack
-- bundle is loaded once, and its copy, when every sprite has the same rect, gives the loaded atlas its texture.
-- (qa-fix-1101f: 设置 → 重新登录 loads the login screen again: its LoginAtlas / BootLoading (main.lua swaps them once, at
-- boot) came back Chinese under the caption labels ("返回" behind "Về"), the boot footer too, and the copies loaded
-- earlier may be gone after a scene change (the lobby 公告 title stayed Chinese). The same bundles as main.lua's SWAP,
-- every layout; a copy that no longer exists is loaded again.)
local ASWAP = {NoticeInsideView_3 = {967563945}, NoticeInsideView_2 = {311145194},
    LoginAtlas = {2951288177, 1815255773, 2033256702, 1064892699, 2371133230, 2514820980, 280343423, 1882688555, 3727487160,
        2405181182, 2520844252}, BootLoading = {2634697001, 2585558525}}
M.aswap = M.aswap or {done = {}, tex = {}, tried = {}}
local function sameRects(a, b)
    local l = a.spriteList
    for k = 0, l.Count - 1 do
        local s = l[k]
        local d = b:GetSprite(s.name)
        if d == nil or d.x ~= s.x or d.y ~= s.y or d.width ~= s.width or d.height ~= s.height then return false end
    end
    return l.Count > 0
end
local function alive(o) return o ~= nil and pcall(function() return o.name end) end
-- iosatlas1213: the iOS image pack names its bundles by the iOS id (manifest field "android" = the Android id), so the
-- swap above found no file on iPhone. A swap target with no iOS bundle at all (311145194, the 公告 title: the iOS client has
-- no such bundle) is shipped as the atlas texture itself (a PNG named <android id>.assetbundle), used when the size matches.
local function iosBundles()
    if M.iosBmap ~= nil then return M.iosBmap end
    M.iosBmap = false
    if UE.Application.platform ~= UE.RuntimePlatform.IPhonePlayer then return false end
    pcall(function()
        local p = UE.Application.persistentDataPath .. '/naruto-bundles/manifest.json'
        if not CS.System.IO.File.Exists(p) then return end
        local files = CS.MiniJSON.Json.Deserialize(CS.System.IO.File.ReadAllText(p)):get_Item('files')
        local m = {}
        for i = 0, files.Count - 1 do
            local f = files[i]
            if f:ContainsKey('android') then m[tostring(f:get_Item('android'))] = tostring(f:get_Item('name')) end
        end
        M.iosBmap = m
    end)
    return M.iosBmap
end
-- (BootLoading: the boot footer, a SpriteRenderer of its own texture banhaoneirong, takes the copy's sprite)
local function footer(c, t)
    local d = c:GetSprite('banhaoneirong')
    if not d then return end
    local R = UE.Resources.FindObjectsOfTypeAll(typeof(UE.SpriteRenderer))
    for k = 0, R.Length - 1 do
        local r = R[k]
        local s = r.sprite
        if s and s.name == 'banhaoneirong' and s.texture and s.texture.name == 'banhaoneirong' then
            local rc, pv = s.rect, s.pivot
            local ns = UE.Sprite.Create(t, UE.Rect(d.x, t.height - d.y - d.height, d.width, d.height), UE.Vector2(pv.x / rc.width, pv.y / rc.height),
                s.pixelsPerUnit * d.width / rc.width, 0, UE.SpriteMeshType.FullRect)
            ns.name = s.name
            r.sprite = ns
        end
    end
end
-- (rv1116, user: the login screen's logo stayed 火影忍者: a UITexture "Logo" over the APK's own texture Naruto-logo (198x95,
-- not in any bundle). It takes the pack's BootLoading atlas sprite Naruto-logo (the NARUTO MOBILE SEA logo) by uvRect.)
local function seaLogo()
    local L = M.seaLogoSrc
    if L == nil or not alive(L[1]) then if M.tspAll then UE.Debug.Log('NarutoLogo no source') end return end
    local d, t = L[1]:GetSprite('Naruto-logo'), L[2]
    if d == nil then if M.tspAll then UE.Debug.Log('NarutoLogo no sprite') end return end
    local T = UE.Object.FindObjectsOfType(typeof(CS.UITexture))
    for k = 0, T.Length - 1 do
        local u = T[k]
        local m = u.mainTexture
        if m and m.name == 'Naruto-logo' then
            u.mainTexture = t
            u.uvRect = UE.Rect(d.x / t.width, (t.height - d.y - d.height) / t.height, d.width / t.width, d.height / t.height)
            if M.tspAll then UE.Debug.Log('NarutoLogo swapped ' .. u.name) end
        end
    end
end
M.seaLogo = seaLogo
local function aswapTrace(list)
    local o = {}
    local function tx(t) return t and (tostring(t.name) .. '#' .. t:GetInstanceID() .. ':' .. t.width .. 'x' .. t.height) or 'nil' end
    for i = 0, list.Length - 1 do
        local a = list[i]
        if ASWAP[a.name] or find(a.name, 'Login') or find(a.name, 'Boot') then
            local m = a.spriteMaterial
            o[#o + 1] = a.name .. '#' .. a:GetInstanceID() .. ' n=' .. a.spriteList.Count .. ' mat=' .. tostring(m and m:GetInstanceID()) ..
                ' tex=' .. tx(m and m.mainTexture) .. ' rep=' .. tostring(select(2, pcall(function() return a.replacement and a.replacement.name end))) .. ' done=' .. tostring(M.aswap.done[a:GetInstanceID()])
        end
    end
    local R = UE.Resources.FindObjectsOfTypeAll(typeof(UE.SpriteRenderer))
    for k = 0, R.Length - 1 do
        local s = R[k].sprite
        if s and s.texture and (find(s.name, 'banhao') or find(s.texture.name, 'Boot') or find(s.texture.name, 'banhao')) then
            o[#o + 1] = 'SR ' .. R[k].name .. ' act=' .. tostring(R[k].gameObject.activeInHierarchy) .. ' sp=' .. s.name .. ' tex=' .. tx(s.texture)
        end
    end
    local T = UE.Object.FindObjectsOfType(typeof(CS.UITexture))
    for k = 0, T.Length - 1 do
        local t = T[k].mainTexture
        o[#o + 1] = 'UT ' .. tostring(T[k].transform.parent and T[k].transform.parent.name) .. '/' .. T[k].name .. ' tex=' .. tx(t)
    end
    -- (zb1126 diag: the atlas the 入场 card's 装备 stamp really draws from)
    pcall(function()
        local SP = UE.Object.FindObjectsOfType(typeof(CS.UISprite))
        for k = 0, SP.Length - 1 do
            local n = SP[k].spriteName
            if n and (find(n, 'zhaungbei') or find(n, 'zhuangbei')) then
                local at = SP[k].atlas
                local m = at and at.spriteMaterial
                o[#o + 1] = 'SP ' .. tostring(SP[k].transform.parent and SP[k].transform.parent.name) .. '/' .. SP[k].name .. ' sp=' .. n ..
                    ' atlas=' .. tostring(at and at.name) .. ' type=' .. tostring(at and at:GetType()) .. ' tex=' .. tx(m and m.mainTexture)
            end
        end
    end)
    local s = table.concat(o, ' | ')
    if s ~= M.aswapLast then M.aswapLast = s; for _, l in ipairs(o) do UE.Debug.Log('NarutoAswap ' .. l) end end
end
function M.atlasSwap()
    local S_ = M.aswap
    if M.seaLogoSrc then local ok, e = pcall(seaLogo); if not ok and M.tspAll then UE.Debug.Log('NarutoLogo err ' .. tostring(e)) end end
    if M.pathLog then pcall(function()
        local L = UE.Object.FindObjectsOfType(typeof(CS.UILabel))
        for i = 0, L.Length - 1 do local l = L[i]; local tx = l.text
            if tx == 'Thế giới' or tx == 'Tổ chức' or tx == 'Hội' then
                local t = l.transform; local q = {}
                for _ = 1, 6 do if t == nil then break end q[#q + 1] = t.name; t = t.parent end
                UE.Debug.Log('NarutoPath scan ' .. table.concat(q, '<') .. '|' .. tx .. ' ' .. l.width .. 'x' .. l.height .. ' fs' .. l.fontSize .. ' ov' .. tostring(l.overflowMethod) .. ' pos' .. tostring(l.transform.localPosition))
            end
        end end) end
    local A = typeof(CS.UIAtlas)
    local list = UE.Resources.FindObjectsOfTypeAll(A)
    if M.tspAll then pcall(aswapTrace, list) end
    local todo = {}
    for i = 0, list.Length - 1 do
        local a = list[i]
        -- (done = the texture given: the login screen loaded again kept the atlas object and reset its material)
        local d = ASWAP[a.name] and S_.done[a:GetInstanceID()]
        if ASWAP[a.name] and (not d or d ~= true and not (a.spriteMaterial and a.spriteMaterial.mainTexture == d)) then todo[#todo + 1] = a end
    end
    for _, a in ipairs(todo) do
        local name = a.name
        local cps = S_.tex[name]
        if cps then
            local n = 0
            for _, cp in ipairs(cps) do if (cp[1] == 'png' or alive(cp[1])) and alive(cp[2]) then n = n + 1 end end
            if n < #cps then S_.tried[name] = nil; cps = nil end
        end
        if cps == nil and not S_.tried[name] then
            S_.tried[name] = true
            cps = {}
            S_.tex[name] = cps
            local before = {}
            local l0 = UE.Resources.FindObjectsOfTypeAll(A)
            for i = 0, l0.Length - 1 do before[l0[i]:GetInstanceID()] = true end
            local map = iosBundles()
            for _, id in ipairs(ASWAP[name]) do
                local fn = id .. '.assetbundle'
                if map then fn = map[fn] end
                local f = fn and UE.Application.persistentDataPath .. '/naruto-bundles/' .. fn
                -- (the pack syncer takes only <digits>.assetbundle names: the PNG keeps the Android id as its name)
                local png = map and f and fn == id .. '.assetbundle' and CS.System.IO.File.Exists(f)
                if f and CS.System.IO.File.Exists(f) then
                    if png then pcall(function()
                        local t, bytes = UE.Texture2D(2, 2), CS.System.IO.File.ReadAllBytes(f)
                        if type(bytes) == 'string' and sub(bytes, 2, 4) ~= 'PNG' then return end
                        if not pcall(function() UE.ImageConversion.LoadImage(t, bytes) end) then t:LoadImage(bytes) end
                        if t.width > 2 then t.name = name; cps[#cps + 1] = {'png', t} end
                    end) else
                        local ab = UE.AssetBundle.LoadFromFile(f)
                        if ab then ab:LoadAllAssets(); ab:Unload(false) end
                    end
                end
            end
            local l1 = UE.Resources.FindObjectsOfTypeAll(A)
            for i = 0, l1.Length - 1 do
                local c = l1[i]
                if c.name == name and not before[c:GetInstanceID()] then
                    S_.done[c:GetInstanceID()] = true -- (the copy itself is no target)
                    local t = c.spriteMaterial and c.spriteMaterial.mainTexture
                    if t then cps[#cps + 1] = {c, t} end
                end
            end
        end
        S_.done[a:GetInstanceID()] = true
        for _, cp in ipairs(cps or {}) do
            local mt = a.spriteMaterial and a.spriteMaterial.mainTexture
            if a.spriteMaterial and (cp[1] == 'png' and mt and mt.width == cp[2].width and mt.height == cp[2].height
                    or cp[1] ~= 'png' and alive(cp[1]) and sameRects(a, cp[1])) then
                a.spriteMaterial.mainTexture = cp[2]
                S_.done[a:GetInstanceID()] = cp[2]
                if name == 'BootLoading' and cp[1] ~= 'png' then pcall(footer, cp[1], cp[2]); M.seaLogoSrc = cp; pcall(seaLogo) end
                -- (the notice may already be drawn: its draw calls copied the material, rebuilt here)
                pcall(function() a:MarkAsChanged() end)
                pcall(function() local ps = CS.UIPanel.list; for i = 0, ps.Count - 1 do ps[i]:RebuildAllDrawCalls() end end)
                UE.Debug.Log('NarutoLang atlas ' .. name .. ' translated')
                break
            end
        end
    end
end
-- (qa-fix-1031: the same notice's text, ContentLabel / title labels, kept the game's Chinese font FZYHJW, which draws
-- à á ì as wide pinyin glyphs: "Ch à o m ừng". The notice is filled at login, before the language hook sees it; its
-- labels holding Latin text get the pack font: body for paragraphs, title for one line.)
function M.noticeFonts()
    local ls = UE.Object.FindObjectsOfType(typeof(L))
    for i = 0, ls.Length - 1 do
        local l = ls[i]
        local f, v = l.trueTypeFont, l.text or ''
        local t, inN = l.transform, false
        -- (qa-fix-1031 #9: the skin name's brush-font pieces, NameLabel/rwmbLbl "澜刃鎏" + "光", are written by the game's
        -- name animation past the text hook; once the name itself is translated they show nothing)
        -- (the other piece holds the whole translated name in the brush bitmap font, which draws it as a stray 光)
        if l.name == 'rwmbLbl' and v ~= '' then
            local p = t.parent and t.parent:GetComponent(typeof(L))
            if p and not find(p.text or '', '[\228-\233]') then M.ticking = true; pcall(function() l.text = '' end); M.ticking = false end
        end
        -- (popups1130: the 公告 list opened from its button (zone screen / settings) is another view, NoticeMainView: the same
        -- font fix, else "C á c" / "M á y" there; any Notice…View ancestor counts)
        for _ = 1, 7 do t = t.parent; if t == nil then break end; local tn = t.name; if find(tn, 'Notice', 1, true) and find(tn, 'View', 1, true) then inN = true; break end end -- (its object is named "Notice/NoticePopView")
        -- (nt1211: the left tabs of NoticeMainView keep the game's own look, white / grey text with an outline on the tab
        -- sprite (the brown below made "Chào Mừng" hard to read); 28 px like the Chinese glyphs; a long title shrinks to stay on one line in the 200 px tab)
        local tab = inN and find(l.transform.parent and l.transform.parent.parent and l.transform.parent.parent.parent and l.transform.parent.parent.parent.name or '', 'NoticeMainViewItem', 1, true) ~= nil
        if tab and v ~= '' then
            local plain = v:gsub('^%[4a2c12%]', '')
            if plain ~= v then M.ticking = true; pcall(function() l.text = plain end); M.ticking = false; v = plain end
            local w28 = l.width * 28 / math.max(1, l.fontSize) -- (28: the pack's title face draws small next to the Chinese)
            local want = w28 > 176 and math.max(16, math.floor(28 * 176 / w28)) or 28
            if want ~= l.fontSize then l.fontSize = want end
        end
        if inN and (f == nil or not find(f.name, '^NarutoFont')) and (l.bitmapFont == nil or l.bitmapFont.isDynamic) and (find(v, '%a') or find(v, '[\195-\198\225]')) then
            local multi = find(v, '\n') or l.height >= l.fontSize * 2
            local pf = multi and packFont('body') or packFont('title') -- (the body face may not be loaded yet at login)
            -- (its font is a dynamic UIFont over FZYHJW: that one is dropped first, else the label keeps using it)
            if pf then if l.bitmapFont ~= nil then l.bitmapFont = nil end; l.trueTypeFont = pf end
        end
        -- (th2: the bitmap font had a dark rim baked in; plain white / yellow on the beige paper is unreadable: dark
        -- brown text, the bright yellow highlights dark orange)
        -- (the label tint multiplies the inline colours: the text is wrapped in the brown instead)
        if inN and not tab and v ~= '' and l.trueTypeFont ~= nil and find(l.trueTypeFont.name, '^NarutoFont') and not find(v, '^%[4a2c12%]') then
            local c = l.color
            if c.r > 0.8 and c.g > 0.8 and c.b > 0.8 then
                local s = v:gsub('%[(%x%x)(%x%x)(%x%x)%]', function(r, g, b)
                    if tonumber(r, 16) >= 224 and tonumber(g, 16) >= 176 and tonumber(b, 16) <= 96 then return '[c45a00]' end
                end)
                M.ticking = true; pcall(function() l.text = '[4a2c12]' .. s end); M.ticking = false
            end
        end
    end
end
local nextMirror, nextSwap, nextPass = 0, 0, 0
-- btn1122: the APK's local-login.lua puts 注册 where the hidden iOS button sits; that spot differs by package name
-- (renamed APK: the two buttons drift far apart). Centre both on the screen, gap = stock (~11 % of a button width).
-- Runs once a second only before login (the APK's own copy of this fix ships with the next APK build).
function M.loginButtons()
    local wins = UE.Object.FindObjectsOfType(typeof(CS.KH.ChooseLoginTypeWin))
    if wins.Length == 0 then return end
    xlua.private_accessible(CS.KH.ChooseLoginTypeWin)
    local win = wins[0]
    local a, t = win._btnWeixin.transform, win._btnQQ.transform
    if not a.gameObject.activeInHierarchy then return end
    local w = CS.NGUIMath.CalculateRelativeWidgetBounds(a).size.x * a.localScale.x
    local cam = CS.NGUITools.FindCameraForLayer(a.gameObject.layer)
    if w <= 0 or cam == nil then return end
    local cx = a.parent:InverseTransformPoint(cam:ViewportToWorldPoint(UE.Vector3(0.5, 0.5, 0))).x
    local y = a.localPosition.y
    if math.abs(a.localPosition.x - (cx - w * 0.555)) < 1 and math.abs(t.localPosition.x - (cx + w * 0.555)) < 1 then return end
    a.localPosition = UE.Vector3(cx - w * 0.555, y, a.localPosition.z)
    t.localPosition = UE.Vector3(cx + w * 0.555, y, t.localPosition.z)
end
-- (sr1206, NRT đợt 12 r3) 秘境探险: the room's 更换忍者 opens the shared team setting (CommonTeamSetting/CommonTeamSettingNewView)
-- with its 通灵兽 / 秘卷 tabs and bottom bar; the original (0.171.22, seen on 5556 06/12) shows the ninja grid only there, the
-- realm no longer uses summons / scrolls (server side since 30/11). While the room is a 秘境 room (CommonRoom ...
-- ExtDataMysticalDuplicate_RB active) those parts are hidden; anything hidden here comes back in the other modes.
M.srHid = M.srHid or {}
function M.mysticalTeam()
    -- (by name: a 'UI Root/…' path is not found, there is more than one UI Root)
    local room = UE.GameObject.Find('ExtDataMysticalDuplicate_RB')
    -- (the view itself is not found by name either: it is reached from its bottom bar, SkillEquiped, and kept)
    local se = UE.GameObject.Find('SkillEquiped')
    if se ~= nil then
        local w = se.transform.parent and se.transform.parent.parent and se.transform.parent.parent.parent and se.transform.parent.parent.parent.parent
        if w ~= nil and find(w.name, '^CommonTeamSetting') then M.srView = w.gameObject end
    end
    local v = M.srView
    if v ~= nil and not pcall(function() return v.activeInHierarchy end) then v = nil; M.srView = nil end
    -- (the 秘境 room stays shown under the team setting: found in this very pass, so a room left earlier never counts)
    local mys = room ~= nil and v ~= nil and v.activeInHierarchy
    if mys then
        local b = v.transform:Find('ContainerAnimator/BGPanel')
        for _, path in ipairs({'Center/SkillEquiped', 'CR/KHTab/ButtonContainer'}) do
            local c = b and b:Find(path)
            if c ~= nil and c.gameObject.activeSelf then c.gameObject:SetActive(false); M.srHid[#M.srHid + 1] = c.gameObject end
        end
    elseif #M.srHid > 0 and (v == nil or not v.activeInHierarchy or not mys) then
        for _, g in ipairs(M.srHid) do pcall(function() if g ~= nil then g:SetActive(true) end end) end
        M.srHid = {}
    end
end
local nextSr = 0
local nextVoice = 0
function M.xtick(now)
    if now >= nextSr and not M.srOff then
        nextSr = now + 0.2
        local ok, e = pcall(M.mysticalTeam)
        if not ok then M.srOff = true; warn('mystical team', e) end
    end
    if now >= nextVoice and not M.voiceOff and M.voiceSync then
        nextVoice = now + 1
        local ok, e = pcall(M.voiceSync, now)
        if not ok then M.voiceOff = true; warn('voice sync', e) end
    end
    if now >= nextSwap and M.active then
        -- (every second for the first 2 minutes, the login notice; then every 5 s)
        nextSwap = now + (now < 120 and 1 or 5)
        local ok, e = pcall(M.atlasSwap)
        if not ok then warn('atlas swap', e) end
    end
    if now >= nextPass and M.active then
        nextPass = now + 1 -- (the label pass: notice fonts, skin name pieces)
        local ok, e = pcall(M.noticeFonts)
        if not ok then warn('notice fonts', e) end
        -- relogin1208 (user 08/12, VPS2: login / register lacked e-mail + forgot): a saved session that went back with
        -- 返回 keeps its token, so the window is also served while the account dialog is open (box set)
        local lst = NARUTO_LOCAL_LOGIN or {}
        if not lst.sessionToken or lst.box ~= nil then pcall(M.loginButtons) end
        local es = {}
        for k, r in pairs(M.tspEdge) do es[k] = r[1] end
        for k, sp in pairs(es) do if not pcall(M.textSprite, sp) then M.tspEdge[k] = nil end end
    end
    for id, w in pairs(M.watch) do
        local ok, e = pcall(function()
            if w.kind == 'chat' then
                if now - w.t > 1.5 then return true end
                if w.label.gameObject.activeInHierarchy then chatShift(w) end
            elseif w.kind == 'frag' then
                fragKeep(w)
            elseif w.kind == 'artLv' then
                if w.label.gameObject.activeInHierarchy then M.artLvFit(w.label) end
            elseif w.kind == 'rowGap' then
                if w.label.gameObject.activeInHierarchy then M.rowGapFit(w.label) end
            elseif w.kind == 'vipdot' then
                if w.label.gameObject.activeInHierarchy then M.vipDot(w.label) end
            elseif w.kind == 'vfont' then
                local l = w.label
                if find(l.text or '', '[\228-\233]') then return true end
                if l.trueTypeFont == nil and l.bitmapFont == nil then l.trueTypeFont = w.font end
            elseif w.kind == 'pvetip' then
                if w.label.gameObject.activeInHierarchy then M.pveFit(w.label) end
            elseif w.kind == 'rcol' then
                if w.label.gameObject.activeInHierarchy then M.rcolFit(w.label) end
            elseif w.kind == 'bubble' then
                if w.label.gameObject.activeInHierarchy then M.bubbleFit(w.label) end
            elseif w.kind == 'prayV' then
                if now - w.t > 2 then return true end
                local l = w.label
                local c = l.gameObject.activeInHierarchy and l.transform:Find('Label')
                if c then
                    local lp = c.localPosition
                    w.x0 = w.x0 or lp.x
                    local x = math.max(w.x0, l.printedSize.x + 6)
                    if math.abs(lp.x - x) > 0.5 then c.localPosition = UE.Vector3(x, lp.y, lp.z) end
                end
            elseif w.kind == 'chestT' then
                if now - w.t > 3 then return true end
                local l = w.label
                if l.gameObject.activeInHierarchy then
                    local bg = l.transform.parent:Find('SpriteBG')
                    bg = bg and bg:GetComponent(typeof(CS.UIWidget))
                    if bg ~= nil then
                        -- (its anchor runs OnUpdate and puts it back 143 px over the frame: anchors stop here)
                        if l.updateAnchors ~= 2 then l.updateAnchors = 2 end -- (UIRect.AnchorUpdate.OnStart)
                        local lp, bp = l.transform.localPosition, bg.transform.localPosition
                        local y = bp.y + bg.height * 0.5 - 32
                        if math.abs(lp.y - y) > 0.5 then l.transform.localPosition = CS.UnityEngine.Vector3(lp.x, y, lp.z) end
                    end
                end
            elseif w.kind == 'brief' then
                if w.label.gameObject.activeInHierarchy then M.briefFit(w) end
            else
                after(w)
            end
        end)
        if not ok and M.pathLog and w.kind == 'rcol' then UE.Debug.Log('NarutoPath rcol watch err ' .. tostring(e)) end
        if not ok or e then M.watch[id] = nil end -- (destroyed, or done)
    end
    -- (#2) a text sprite label shows only while the game shows its sprite (enabled, not faded out)
    if now >= nextMirror then
        nextMirror = now + 0.3
        for id, lab in pairs(M.tspOf) do
            local sp = M.tspSp[id]
            local ok, on = pcall(function()
            local at = sp.atlas
            if at ~= nil and MIRROR[at.name] then return sp:CalculateFinalAlpha(UE.Time.frameCount) > 0.01 end
            -- (qa-verify-1101 vip: the TOP UP tabs' selected captions tequan1 / dianquan1 sit in a container the toggle
            -- fades. A disabled widget no longer updates its "visible by alpha" flag: hidden while its tab was faded out,
            -- the sprite kept final alpha 0 for good and so did its label (alpha chain), the selected tab stayed empty.
            -- Both are told again here; the label's panel re-checks that only when the label moves.)
            local a = sp.alpha
            if a > 0.01 and math.abs(lab.alpha - a) > 0.01 then lab.alpha = a end
            if M.tspHid[id] == false then pcall(function()
                sp:UpdateVisibility(true, true)
                lab:UpdateVisibility(sp:CalculateFinalAlpha(UE.Time.frameCount) > 0.001, true)
            end) end
            return (M.tspHid[id] == false and a > 0.01) or (sp.enabled and a > 0.01)
        end)
            if not ok then M.tspOf[id] = nil; M.tspSp[id] = nil; M.tspHid[id] = nil
            else pcall(function() if on and not M.tspOn(sp) then on = false end; if lab.enabled ~= on then lab.enabled = on end end) end
        end
    end
end
-- 2026-11-01 (qa-fix-1101c, QA aid, read-only): when <persistentDataPath>/naruto-probe-cjk exists, every visible UILabel
-- still showing Chinese is logged once with its path (logcat "NarutoProbe"), then the trigger file is deleted.
-- (adb shell touch /sdcard/Android/data/com.tencent.KiHan/files/naruto-probe-cjk)
local nextProbe = 0
local function probeCjk(now)
    if now < nextProbe then return end
    nextProbe = now + 2
    local f = UE.Application.persistentDataPath .. '/naruto-probe-cjk'
    -- (qa-fix-1101k: naruto-probe-all logs every visible label, with its size, position and overflow)
    local fa = UE.Application.persistentDataPath .. '/naruto-probe-all'
    local all = CS.System.IO.File.Exists(fa)
    if all then CS.System.IO.File.Delete(fa) elseif not CS.System.IO.File.Exists(f) then return else CS.System.IO.File.Delete(f) end
    local ls = UE.Object.FindObjectsOfType(typeof(L))
    UE.Debug.Log('NarutoProbe labels ' .. tostring(ls.Length))
    for i = 0, ls.Length - 1 do
        local l = ls[i]
        local okp, ep = pcall(function()
            local v = l.text
            if v == nil or not all and not find(v, '[\228-\233]') or not l.gameObject.activeInHierarchy then return end
            local t, p, n = l.transform, l.name, 0
            while t.parent and n < 12 do t = t.parent; p = t.name .. '/' .. p; n = n + 1 end
            local q, c = l.transform.position, l.worldCorners
            UE.Debug.Log(format('NarutoProbe %s | %s | fs=%d rot=%d w=%d h=%d ov=%d pv=%d pos=%.2f,%.2f x=%.2f..%.2f pr=%s a=%.2f fa=%.2f en=%s font=%s', p, v, l.fontSize,
                math.floor(l.transform.eulerAngles.z), l.width, l.height, l.overflowMethod:GetHashCode(), l.rawPivot:GetHashCode(), q.x, q.y,
                c[0].x, c[2].x, tostring(l.printedSize), l.alpha, l.finalAlpha, tostring(l.enabled), tostring(l.trueTypeFont and l.trueTypeFont.name or (l.bitmapFont and l.bitmapFont.name))))
        end)
        if not okp and i < 3 then UE.Debug.Log('NarutoProbe err ' .. tostring(ep)) end
    end
    if not all then return end
    local ss = UE.Object.FindObjectsOfType(typeof(S))
    for i = 0, ss.Length - 1 do
        local s = ss[i]
        pcall(function()
            if not s.enabled or not s.gameObject.activeInHierarchy or s.width > 600 then return end
            local t, p, n = s.transform, s.name, 0
            while t.parent and n < 4 do t = t.parent; p = t.name .. '/' .. p; n = n + 1 end
            local c = s.worldCorners
            UE.Debug.Log(format('NarutoProbeS %s | %s/%s | %dx%d x=%.2f..%.2f y=%.2f..%.2f', p, tostring(s.atlas and s.atlas.name), tostring(s.spriteName), s.width, s.height,
                c[0].x, c[2].x, c[0].y, c[2].y))
        end)
    end
    -- (ev1218b: the textures too, "NarutoProbeT path | texture WxH": the battle guide pictures are UITextures)
    local ts = UE.Object.FindObjectsOfType(typeof(CS.UITexture))
    for i = 0, ts.Length - 1 do
        local s = ts[i]
        pcall(function()
            if not s.enabled or not s.gameObject.activeInHierarchy then return end
            local t, p, n = s.transform, s.name, 0
            while t.parent and n < 4 do t = t.parent; p = t.name .. '/' .. p; n = n + 1 end
            local tx = s.mainTexture
            UE.Debug.Log(format('NarutoProbeT %s | %s %dx%d', p, tostring(tx and tx.name), tx and tx.width or 0, tx and tx.height or 0))
        end)
    end
end
-- (main.lua calls NARUTO_LANG.tick every frame; M.tick0 is local-lang.lua's own, kept across pack reloads)
M.tick0 = M.tick0 or M.tick
local nextX, fails = 0, 0
-- perf1212 (user 12/12: "lag hơn bản gốc, fps không bằng"): local-lang.lua's tick only sets texts of its own (the marquee
-- slice every 0.15 s per scrolling label, short wording on re-fit), all with M.ticking on, which the set_text hook passes
-- through unchanged. Each of them still crossed the C# -> Lua bridge (~145 sets/s in an idle lobby on 5558, about 7% of
-- the frame time): the hook is off while that tick runs, so those sets go straight to NGUI.
function M.tick()
    if M.pflush then M.pflush() end
    local t0 = M.pnow and M.pnow()
    local hk = hooks.set
    if hk ~= nil and L._set_text_1x200 == hk then
        L._set_text_1x200 = nil
        local ok, e = pcall(M.tick0)
        L._set_text_1x200 = hk
        if not ok then error(e, 0) end
    else
        M.tick0()
    end
    if t0 then M.pt('tick0', t0) end
    -- relogin1208b (user 09/12: "bấm vào nó load chớp 1 cái"): the e-mail / forgot rows go in the frame the account
    -- dialog opens (it is new when its title label is), not up to a second later from the 1 s login-window pass
    local lst = NARUTO_LOCAL_LOGIN
    local A9 = M.mail1129
    if A9 and A9.saved and A9.clear then
        local ok, on = pcall(function() return A9.saved.acct.gameObject.activeInHierarchy and lst ~= nil and lst.box ~= nil end)
        if not (ok and on) then pcall(A9.clear) end
    end
    if A9 and A9.saved and A9.repaint and A9.repaint > 0 then
        A9.repaint = A9.repaint - 1
        if A9.repaint == 0 and A9.repaintNow then pcall(A9.repaintNow) end
    end
    if lst and lst.box ~= nil and lst.title ~= nil and A9 and A9.augment and A9.doneTitle ~= lst.title and not M.augOff then
        local ok, e = pcall(A9.augment, lst.register == true)
        if not ok then M.augOff = true; warn('mail1129 open', e) end
    end
    local now = UE.Time.unscaledTime
    if now < nextX or fails > 20 then return end
    t0 = M.pnow and M.pnow()
    pcall(probeCjk, now)
    if t0 then M.pt('probeCjk', t0) end
    nextX = now + 0.05
    t0 = M.pnow and M.pnow()
    local ok, e = pcall(M.xtick, now)
    if t0 then M.pt('xtick', t0) end
    if not ok then fails = fails + 1; warn('xtick', e) end
end

-- 2026-11-01 (qa-fix-1101c): the ninja search (Ninja screen UICharacterList, practice team picker) compares the typed
-- text with the Chinese names only: "Itachi" / "Sakura" found nothing. A query without Chinese is matched against the
-- translated names (KHDataManager.GetNinjaDataList, case-insensitive) and the game searches the Chinese piece the hits
-- share (宇智波鼬 for 宇智波鼬 + 宇智波鼬[晓·朱]; else the base name with the most hits). Chinese queries are untouched.
local lower = string.lower
local function plain(s) return lower((gsub(gsub(gsub(s, '%[%x%x%x%x%x%x%]', ''), '%[%-%]', ''), '^%s+', ''))) end
local function ninjaIndex()
    if M.ninjaIdx and M.ninjaIdx.code == M.code then return M.ninjaIdx end
    local idx, seen = {code = M.code}, {}
    local list = CS.KH.KHDataManager.GetNinjaDataList()
    for i = 0, list.Count - 1 do
        local d = list[i]
        local zh = d and d.name
        if zh and zh ~= '' and not seen[zh] then
            seen[zh] = true
            local tr = translate(zh)
            if tr and tr ~= zh then idx[#idx + 1] = {zh, plain(tr)} end
        end
    end
    if #idx > 0 then M.ninjaIdx = idx end
    return idx
end
-- the longest run of characters (with Chinese in it) every hit contains ('' when none)
local function common(hits)
    table.sort(hits, function(a, b) return #a < #b end)
    local cs = {}
    for c in hits[1]:gmatch('[\1-\127\194-\244][\128-\191]*') do cs[#cs + 1] = c end
    for len = #cs, 1, -1 do
        for i = 1, #cs - len + 1 do
            local piece = table.concat(cs, '', i, i + len - 1)
            if find(piece, '[\228-\233]') then
                local all = true
                for j = 2, #hits do if not find(hits[j], piece, 1, true) then all = false; break end end
                if all then return piece end
            end
        end
    end
    return ''
end
function M.zhQuery(q)
    if not M.active or q == nil or q == '' or find(q, '[\228-\233]') then return nil end
    local ql = plain((gsub(q, '%s+$', '')))
    if ql == '' then return nil end
    local hits = {}
    for _, e in ipairs(ninjaIndex()) do if find(e[2], ql, 1, true) then hits[#hits + 1] = e[1] end end
    if #hits == 0 then return nil end
    local c = common(hits)
    if c ~= '' then return c end
    local n, best, bn = {}, nil, 0
    for _, h in ipairs(hits) do
        local b = match(h, '^([^%[]+)') or h
        n[b] = (n[b] or 0) + 1
        if n[b] > bn then best, bn = b, n[b] end
    end
    return best
end
function M.installSearch()
    if M.searchHooked then return end
    M.searchHooked = true
    local ok, e = pcall(function()
        local U = CS.KH.UICharacterList
        xlua.private_accessible(U)
        hooks.nfilter = CS.ILRuntime.ILBridge(function(args)
            local self, typ, s = args[0], args[1], args[2]
            local okz, z = pcall(M.zhQuery, s)
            if not okz then warn('ninja search', z); z = nil end
            if M.trace and z then UE.Debug.Log(format('NarutoLang search %s => %s', tostring(s), z)) end
            U._GetFilterDatas_2x145 = nil
            local ok2, e2 = pcall(function() self:GetFilterDatas(typ, z or s or '') end)
            U._GetFilterDatas_2x145 = hooks.nfilter
            if not ok2 then error(e2, 0) end
        end)
        U._GetFilterDatas_2x145 = hooks.nfilter
    end)
    if not ok then warn('hook ninja search', e) end
    ok, e = pcall(function()
        local P = CS.PracticeFieldSetTeamView
        xlua.private_accessible(P)
        xlua.private_accessible(CS.UIInput)
        hooks.psearch = CS.ILRuntime.ILBridge(function(args)
            local self = args[0]
            local inp = self.lb_input
            local v = inp and inp.mValue
            local okz, z = pcall(M.zhQuery, v)
            if okz and z then inp.mValue = z end
            P._OnSearchSubmit_x = nil
            local ok2, e2 = pcall(function() self:OnSearchSubmit() end)
            P._OnSearchSubmit_x = hooks.psearch
            if okz and z then pcall(function() inp.mValue = v end) end
            if not ok2 then error(e2, 0) end
        end)
        P._OnSearchSubmit_x = hooks.psearch
    end)
    if not ok then warn('hook practice search', e) end
end

-- 2026-11-01 (qa-fix-1101c): KH.RwmbUtil.setFont(root, name) draws the characters of a ninja name that the game font
-- lacks (美 / 冥 of 照美冥) as brush-font child labels under the name label. The name label shows its translation
-- ("Mei"), and the brush pieces "冥美" stayed over it (duel team line-up): when the name has a translation, its child
-- labels holding a piece of the Chinese are emptied.
local function rwmbAfter(root, str)
    if not M.active or root == nil or type(str) ~= 'string' or str == '' or translate(str) == nil then return end
    local rid = root:GetInstanceID()
    local ls = root:GetComponentsInChildren(typeof(L), true)
    for i = 0, ls.Length - 1 do
        local l = ls[i]
        if l.gameObject:GetInstanceID() ~= rid then
            local v = l.text
            if v and v ~= '' and find(v, '[\228-\233]') and #v < #str and find(str, v, 1, true) then
                M.ticking = true; l.text = ''; M.ticking = false
            end
        end
    end
end
function M.installRwmb()
    if M.rwmbHooked then return end
    M.rwmbHooked = true
    local ok, e = pcall(function()
        local R = CS.KH.RwmbUtil
        xlua.private_accessible(R)
        hooks.rwmb2 = CS.ILRuntime.ILBridge(function(args)
            local self, root, str = args[0], args[1], args[2]
            R._setFont_2x245 = nil
            local ok2, e2 = pcall(function() self:setFont(root, str) end)
            R._setFont_2x245 = hooks.rwmb2
            if not ok2 then error(e2, 0) end
            local ok3, e3 = pcall(rwmbAfter, root, str)
            if not ok3 then warn('rwmb', e3) end
        end)
        R._setFont_2x245 = hooks.rwmb2
        hooks.rwmb3 = CS.ILRuntime.ILBridge(function(args)
            local self, root, str, lay = args[0], args[1], args[2], args[3]
            R._setFont_3x139 = nil
            local ok2, e2 = pcall(function() self:setFont(root, str, lay) end)
            R._setFont_3x139 = hooks.rwmb3
            if not ok2 then error(e2, 0) end
            local ok3, e3 = pcall(rwmbAfter, root, str)
            if not ok3 then warn('rwmb', e3) end
        end)
        R._setFont_3x139 = hooks.rwmb3
        -- d39 (NRT đợt 39: 双人 ninja, 忍者 screen): the form put first is white and the other grey, but setColor tints the brush
        -- child labels only; the name label itself, which shows the translation, takes the same colour.
        hooks.rwmbC = CS.ILRuntime.ILBridge(function(args)
            local self, root, col = args[0], args[1], args[2]
            R._setColor_2x47 = nil
            local ok2, e2 = pcall(function() self:setColor(root, col) end)
            R._setColor_2x47 = hooks.rwmbC
            if not ok2 then error(e2, 0) end
            pcall(function()
                local nm = root.name
                if nm ~= 'NameA' and nm ~= 'NameB' then return end
                -- as a gradient of one colour: the switch animation writes label.color (white) on every frame
                root.applyGradient = M.active and true or false
                if M.active then root.gradientTop = col; root.gradientBottom = col end
            end)
        end)
        R._setColor_2x47 = hooks.rwmbC
    end)
    if not ok then warn('hook rwmb', e) end
end

if M.code ~= 'zh' and not M.zhArt then M.installSprites(); M.installSearch(); M.installRwmb() end

-- dollar-1102 (backend/work/dollar-1102.md): the account "$" wallet on the client. Lives here (pack extra.lua), not in the
-- fixed-size main.lua. Prices and balance come from the server (/local-pay/prices, /local-pay/wallet); "$0.99" in every
-- language. M.wallet survives a pack reload; hooks are installed once and call the current handlers (W.h[...]).
--  * money: every "¥<number>" of a shown text (the translations write RMB prices that way, backend/tools/dollar_texts.py;
--    the game's own "¥25" / "￥198" labels too) becomes the "$" price on the server's tier curve (6 元 = $0.99 ...).
--  * 充值: each 金币 / 点券 tier shows its "$" price; a tap opens our confirm box (price, balance before / after) and, on OK,
--    sends ZONE_PLACE_ORDER with pt_data "wallet:<key>": the server takes the "$" and grants the tier at once (its reply
--    carries the 金币 / 点券 / VIP change). The window shows the balance under the VIP line. The native Midas flow is never used.
--  * 直购 (Pay.DirectPurchase, 忍法帖 豪华版 / 传说版): same box, ZONE_IDP_BUY_GOOD with the key, then the feature's callback(0).
--    A 直购 the server does not sell keeps the old behaviour.
do
local W = M.wallet or {}
M.wallet = W
W.h = W.h or {}
W.items = W.items or {}
W.tiers = W.tiers or {{600, 99}, {1200, 199}, {1800, 299}, {2500, 399}, {3000, 499}, {4500, 699}, {5000, 799}, {6800, 999},
    {9800, 1499}, {12800, 1999}, {16800, 2499}, {19800, 2999}, {32800, 4999}, {64800, 9999}}
local floor = math.floor
local YEN, FYEN = '\194\165', '\239\191\165'
local T = {
    en = {bal = 'Balance: {1}', ask = 'Buy {1} for {2}?\nBalance: {3} → {4}', short = 'Not enough $ balance ({1}).\n$ top-up will open on the website.',
        ok = 'Purchase complete! Balance: {1}', fail = 'Purchase not completed, please try again later', owned = 'You already own this', busy = 'Processing your purchase, please wait', soldout = 'Purchase limit reached'},
    vi = {bal = 'Số dư: {1}', ask = 'Mua {1} với giá {2}?\nSố dư: {3} → {4}', short = 'Số dư $ không đủ ({1}).\nNạp $ sẽ mở trên website.',
        ok = 'Mua thành công! Số dư: {1}', fail = 'Giao dịch chưa hoàn tất, vui lòng thử lại sau', owned = 'Bạn đã sở hữu gói này', busy = 'Đang xử lý giao dịch, vui lòng chờ', soldout = 'Đã đạt giới hạn mua'},
    ja = {bal = '残高: {1}', ask = '{1}を{2}で購入しますか？\n残高: {3} → {4}', short = '$残高が不足しています（{1}）。\n$のチャージはウェブサイトで開始予定です。',
        ok = '購入完了！残高: {1}', fail = '購入が完了しませんでした。しばらくしてからお試しください', owned = 'すでに所持しています', busy = '購入処理中です。お待ちください', soldout = '購入上限に達しました'},
    ko = {bal = '잔액: {1}', ask = '{1}을(를) {2}에 구매하시겠습니까?\n잔액: {3} → {4}', short = '$ 잔액이 부족합니다 ({1}).\n$ 충전은 웹사이트에서 열릴 예정입니다.',
        ok = '구매 완료! 잔액: {1}', fail = '구매가 완료되지 않았습니다. 잠시 후 다시 시도하세요', owned = '이미 보유하고 있습니다', busy = '구매 처리 중입니다. 잠시 기다려 주세요', soldout = '구매 한도에 도달했습니다'},
    th = {bal = 'ยอดเงิน: {1}', ask = 'ซื้อ {1} ราคา {2} หรือไม่?\nยอดคงเหลือ: {3} → {4}', short = 'ยอด $ ไม่พอ ({1})\nการเติม $ จะเปิดบนเว็บไซต์เร็วๆ นี้',
        ok = 'ซื้อสำเร็จ! ยอดคงเหลือ: {1}', fail = 'การซื้อยังไม่สำเร็จ โปรดลองอีกครั้งภายหลัง', owned = 'คุณมีรายการนี้แล้ว', busy = 'กำลังดำเนินการซื้อ โปรดรอสักครู่', soldout = 'ซื้อครบจำนวนที่จำกัดแล้ว'},
    id = {bal = 'Saldo: {1}', ask = 'Beli {1} seharga {2}?\nSaldo: {3} → {4}', short = 'Saldo $ tidak cukup ({1}).\nIsi ulang $ akan dibuka di situs web.',
        ok = 'Pembelian berhasil! Saldo: {1}', fail = 'Pembelian belum selesai, coba lagi nanti', owned = 'Kamu sudah memiliki ini', busy = 'Sedang memproses pembelian, harap tunggu', soldout = 'Batas pembelian tercapai'},
    pt = {bal = 'Saldo: {1}', ask = 'Comprar {1} por {2}?\nSaldo: {3} → {4}', short = 'Saldo em $ insuficiente ({1}).\nA recarga de $ será aberta no site.',
        ok = 'Compra concluída! Saldo: {1}', fail = 'A compra não foi concluída, tente novamente mais tarde', owned = 'Você já possui este item', busy = 'Processando a compra, aguarde', soldout = 'Limite de compras atingido'},
    ms = {bal = 'Baki: {1}', ask = 'Beli {1} dengan harga {2}?\nBaki: {3} → {4}', short = 'Baki $ tidak mencukupi ({1}).\nTambah nilai $ akan dibuka di laman web.',
        ok = 'Pembelian berjaya! Baki: {1}', fail = 'Pembelian belum selesai, sila cuba lagi nanti', owned = 'Anda sudah memiliki item ini', busy = 'Sedang memproses pembelian, sila tunggu', soldout = 'Had pembelian telah dicapai'},
    zh = {bal = '余额：{1}', ask = '是否以{2}购买{1}？\n余额：{3} → {4}', short = '$余额不足（{1}）。\n$充值将在网站上开放。',
        ok = '购买成功！余额：{1}', fail = '购买未完成，请稍后再试', owned = '你已拥有该商品', busy = '正在处理购买，请稍候', soldout = '已达到购买上限'},
}
-- topup1128: the "Top up" button in place of the 客服 link (W.showTopup) and its error tip
for code, t in pairs({en = {top = 'Top up', topfail = 'Cannot open the top-up page, please try again later', askTop = 'Not enough $ balance.\nPrice: {1}   Balance: {2}\nTop up now?'},
    vi = {top = 'Nạp', topfail = 'Không mở được trang nạp, vui lòng thử lại sau', askTop = 'Số dư $ không đủ.\nGiá: {1}   Số dư: {2}\nNạp thêm ngay?'},
    zh = {top = '充值', topfail = '无法打开充值页面，请稍后再试', askTop = '$余额不足。\n价格：{1}   余额：{2}\n立即充值？'},
    ja = {top = 'チャージ', topfail = 'チャージページを開けません。しばらくしてからお試しください', askTop = '$残高が不足しています。\n価格: {1}   残高: {2}\n今すぐチャージしますか？'},
    ko = {top = '충전', topfail = '충전 페이지를 열 수 없습니다. 잠시 후 다시 시도하세요', askTop = '$ 잔액이 부족합니다.\n가격: {1}   잔액: {2}\n지금 충전하시겠습니까?'},
    th = {top = 'เติมเงิน', topfail = 'ไม่สามารถเปิดหน้าเติมเงินได้ โปรดลองอีกครั้งภายหลัง', askTop = 'ยอด $ ไม่เพียงพอ\nราคา: {1}   ยอดคงเหลือ: {2}\nเติมเงินตอนนี้หรือไม่?'},
    id = {top = 'Isi Saldo', topfail = 'Halaman isi ulang tidak dapat dibuka, coba lagi nanti', askTop = 'Saldo $ tidak cukup.\nHarga: {1}   Saldo: {2}\nIsi saldo sekarang?'},
    pt = {top = 'Recarregar', topfail = 'Não foi possível abrir a página de recarga, tente novamente mais tarde', askTop = 'Saldo em $ insuficiente.\nPreço: {1}   Saldo: {2}\nRecarregar agora?'},
    ms = {top = 'Tambah Nilai', topfail = 'Halaman tambah nilai tidak dapat dibuka, sila cuba lagi nanti', askTop = 'Baki $ tidak mencukupi.\nHarga: {1}   Baki: {2}\nTambah nilai sekarang?'}}) do
    if T[code] then for k, v in pairs(t) do T[code][k] = v end end
end
function W.text(key, ...)
    local s = (T[M.tc] or T.en)[key] or T.en[key] or key
    local args = {...}
    return (gsub(s, '{(%d)}', function(i) return tostring(args[tonumber(i)] or '') end))
end
-- pay1212 (players on shinobi 12/12: "mua gói lỗi"): on our servers every real-money tap must end in the "$" wallet. When the
-- price list could not be fetched (network, a world restart, a session taken over: 401) or the product is not on it, the
-- tap used to fall through to the native Midas flow, which can only fail ("支付验证过期…"). Now it says why in the player's
-- language, reports the product to the server (client-error "wallet nosale …", so a missing price shows in the log), and
-- leaves the native flow alone. A world whose wallet is off (prices answer enabled = false) keeps the native flow.
for code, t in pairs({en = {nosale = 'This pack is not on sale yet, please try again later', noreach = 'Cannot reach the payment server, please try again later'},
    vi = {nosale = 'Gói này chưa mở bán, vui lòng thử lại sau', noreach = 'Không kết nối được máy chủ thanh toán, vui lòng thử lại sau'},
    zh = {nosale = '该礼包暂未开售，请稍后再试', noreach = '无法连接支付服务器，请稍后再试'},
    ja = {nosale = 'このパックはまだ販売されていません。しばらくしてからお試しください', noreach = '決済サーバーに接続できません。しばらくしてからお試しください'},
    ko = {nosale = '이 패키지는 아직 판매되지 않습니다. 잠시 후 다시 시도하세요', noreach = '결제 서버에 연결할 수 없습니다. 잠시 후 다시 시도하세요'},
    th = {nosale = 'แพ็กนี้ยังไม่เปิดขาย โปรดลองอีกครั้งภายหลัง', noreach = 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ชำระเงินได้ โปรดลองอีกครั้งภายหลัง'},
    id = {nosale = 'Paket ini belum dijual, coba lagi nanti', noreach = 'Tidak dapat terhubung ke server pembayaran, coba lagi nanti'},
    pt = {nosale = 'Este pacote ainda não está à venda, tente novamente mais tarde', noreach = 'Não foi possível conectar ao servidor de pagamento, tente novamente mais tarde'},
    ms = {nosale = 'Pek ini belum dijual, sila cuba lagi nanti', noreach = 'Tidak dapat menyambung ke pelayan pembayaran, sila cuba lagi nanti'}}) do
    if T[code] then for k, v in pairs(t) do T[code][k] = v end end
end
local lastNosale = {}
-- true when the tap was answered here (the caller then skips the native flow)
function W.stopNative(where, key)
    if NARUTO_SERVER_URL == nil or W.enabled == false then return false end
    local why = W.enabled == true and 'nosale' or 'noreach'
    pcall(function() CS.KH.UIAPI.ShowMsgTip(W.text(why)) end)
    pcall(UE.Debug.Log, 'NarutoWallet stop ' .. tostring(where) .. ' ' .. tostring(key) .. ' ' .. why)
    pcall(function()
        local st = NARUTO_LOCAL_LOGIN
        local now = UE.Time.unscaledTime
        local k = tostring(where) .. tostring(key) .. why
        if st == nil or not st.sessionToken or (lastNosale[k] or -1e9) > now - 60 then return end
        lastNosale[k] = now
        local text = string.format('lang %s wallet %s %s at %s', tostring(M.code), why, tostring(key), tostring(where))
        local r = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. '/local-game/client-error', 'POST')
        r.uploadHandler = UE.Networking.UploadHandlerRaw(CS.System.Text.Encoding.UTF8:GetBytes(text))
        r:SetRequestHeader('Content-Type', 'text/plain')
        r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(st.sessionToken))
        r.timeout = 15
        r:SendWebRequest()
    end)
    return true
end
local function round(x) return floor(x + 0.5) end
local function snap(c, lo, hi)
    local s = round(c / 100) * 100 - 1
    if s < 99 then s = round(c) end
    return math.max(lo, math.min(hi, s))
end
-- RMB fen -> cents: the server's curve (WalletStore.Curve), same rules.
function W.usd(fen)
    fen = tonumber(fen) or 0
    if fen <= 0 then return 0 end
    local t = W.tiers
    if #t == 0 then return math.max(1, round(fen * 99 / 600)) end
    for _, p in ipairs(t) do if p[1] == fen then return p[2] end end
    local first, last = t[1], t[#t]
    if fen < first[1] then return math.max(1, round(fen * first[2] / first[1])) end
    if fen > last[1] then return snap(fen * last[2] / last[1], last[2], math.huge) end
    for i = 2, #t do
        local a, b = t[i - 1], t[i]
        if fen > a[1] and fen < b[1] then return snap(a[2] + (fen - a[1]) / (b[1] - a[1]) * (b[2] - a[2]), a[2], b[2]) end
    end
    return last[2]
end
function W.fmt(c)
    c = floor(tonumber(c) or 0)
    local neg = c < 0; if neg then c = -c end
    local d = tostring(floor(c / 100))
    d = gsub(gsub(d, '^(%d+)(%d%d%d)$', '%1,%2'), '^(%d+)(%d%d%d),', '%1,%2,')
    return (neg and '-' or '') .. '$' .. d .. '.' .. format('%02d', c % 100)
end
-- sale1224 (owner 24/12 "xem làm hết các chỗ"): a price or top-up threshold inside a sentence also shows what the player
-- really pays (the server's Discount: rounded down, min 1 cent); an "原价" (original price) text keeps the list price.
function W.off(c)
    local pct = W.sale or 0
    if pct <= 0 or c <= 0 then return c end
    return math.max(1, c * (100 - pct) // 100)
end
local function yuan(n) return W.fmt(W.off(W.usd(round((tonumber(n) or 0) * 100)))) end
local function yuanList(n) return W.fmt(W.usd(round((tonumber(n) or 0) * 100))) end
-- "¥25" / "￥198" / "¥[ffcc00]25" -> "$3.99" / "$29.99" / "[ffcc00]$3.99"
function W.money(s, list)
    if type(s) ~= 'string' or not (find(s, YEN, 1, true) or find(s, FYEN, 1, true)) then return s end
    -- 角都金库 "累计充值50元后可888金币解锁0/50": the progress at the end has no 元; same threshold = same unit
    do
        local n, b = match(s, YEN .. '(%d+)'), match(s, '%d+/(%d+)%s*$')
        if n ~= nil and n == b then s = gsub(s, '%s*(%d+)/(%d+)%s*$', ' ' .. YEN .. '%1/' .. YEN .. '%2') end
    end
    for _, y in ipairs({YEN, FYEN}) do
        s = gsub(s, y .. '%s*(%[%x%x%x%x%x%x%])', '%1' .. y)
        -- a progress "30/¥50" / "[ffcc00]30[-]/¥50": both sides are 元, so the left one is money too
        s = gsub(s, '(%d+%.?%d*)(%[%-%]/)' .. y .. '(%d)', y .. '%1%2' .. y .. '%3')
        s = gsub(s, '(%d+%.?%d*)(%[%x%x%x%x%x%x%]/)' .. y .. '(%d)', y .. '%1%2' .. y .. '%3')
        s = gsub(s, '(%d+%.?%d*)/' .. y .. '(%d)', y .. '%1/' .. y .. '%2')
        s = gsub(s, y .. y, y)
        s = gsub(s, y .. '%s*(%d+%.?%d*)', list and yuanList or yuan)
    end
    return s
end
function W.item(key) return W.items[key] end
-- dq1102: the 点券 tier of a UIPayTicketItem. PayNumber is not always the 点券 amount (on 0.170 it was the RMB price: the
-- tap fell back to the native flow); the shown amount ("60" in its Number label) or the price decides then.
function W.ticketOf(item)
    local n = tonumber(item.PayNumber)
    local it = n and W.byAmount(2, n)
    if it then return it end
    local shown = item.Number ~= nil and tonumber(match(tostring(item.Number.text), '(%d+)'))
    it = shown and W.byAmount(2, shown)
    if it then return it end
    for _, x in pairs(W.items) do if x.type == 2 and n and x.fen == n * 100 then return x end end
end
function W.byAmount(kind, amount)
    for _, it in pairs(W.items) do if it.type == kind and it.amount == amount then return it end end
end
local function tip(text) pcall(function() CS.KH.UIAPI.ShowMsgTip(text) end) end
local function state() return NARUTO_LOCAL_LOGIN or {} end
local function jget(d, k) if d ~= nil and d:ContainsKey(k) then return d:get_Item(k) end end
local function getJson(path, done)
    if NARUTO_SERVER_URL == nil then return done(nil) end
    local r = UE.Networking.UnityWebRequest.Get(NARUTO_SERVER_URL .. path)
    r.timeout = 10
    r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(state().sessionToken or ''))
    W.inflight = W.inflight or {}
    W.inflight[r] = true
    r:SendWebRequest():completed('+', function(_)
        local ok, e = pcall(function()
            if r.responseCode ~= 200 then return done(nil) end
            done(CS.MiniJSON.Json.Deserialize(r.downloadHandler.text))
        end)
        if not ok then warn('wallet http', e); pcall(done, nil) end
        W.inflight[r] = nil
        pcall(function() r:Dispose() end)
    end)
end
W.getJson, W.jget, W.tip = getJson, jget, tip -- (chatdot1224)
-- Prices (cached by version) + balance; after(ok).
function W.refresh(after)
    getJson('/local-pay/prices', function(p)
        if p ~= nil and jget(p, 'enabled') == true then
            W.enabled = true
            local tiers, list = {}, jget(p, 'tiers')
            for i = 0, (list and list.Count or 0) - 1 do
                local t = list[i]; tiers[#tiers + 1] = {tonumber(jget(t, 'rmb_fen')), tonumber(jget(t, 'usd_cents'))}
            end
            if #tiers > 0 then table.sort(tiers, function(a, b) return a[1] < b[1] end); W.tiers = tiers end
            local items, il = {}, jget(p, 'items')
            for i = 0, (il and il.Count or 0) - 1 do
                local t = il[i]; local c = jget(t, 'usd_cents')
                local o = jget(t, 'orig_cents') -- sale1214: the list price, struck under a lower charged price
                items[tostring(jget(t, 'key'))] = {key = tostring(jget(t, 'key')), type = tonumber(jget(t, 'type')), amount = tonumber(jget(t, 'amount')),
                    fen = tonumber(jget(t, 'rmb_fen')), cents = c ~= nil and tonumber(c) or nil, orig = o ~= nil and tonumber(o) or nil}
            end
            W.items = items
            local sale = jget(p, 'sale')
            W.sale = sale ~= nil and tonumber(jget(sale, 'pct')) or 0
        elseif p ~= nil then W.enabled = false end
        W.unreached = p == nil
        getJson('/local-pay/wallet', function(b)
            if b ~= nil and jget(b, 'enabled') == true then W.balance = tonumber(jget(b, 'balance_cents')) end
            if b ~= nil and M.onWalletPaid ~= nil then pcall(M.onWalletPaid, jget(b, 'paid'), jget) end -- firebase1211
            W.showBalance()
            if after then after(W.enabled == true) end
        end)
    end)
end
-- protobuf: just what our two requests / replies need
local function varint(n)
    local t = {}
    repeat local b = n % 128; n = (n - b) // 128; if n > 0 then b = b + 128 end; t[#t + 1] = string.char(b) until n == 0
    return table.concat(t)
end
local function pstr(tag, s) return varint(tag * 8 + 2) .. varint(#s) .. s end
local function pint(tag, n) return varint(tag * 8) .. varint(n) end
local function readVarint(s, i)
    local n, mul = 0, 1
    while true do
        local b = s:byte(i); if b == nil then return nil, i end
        n = n + (b % 128) * mul; i = i + 1
        if b < 128 then return n, i end
        mul = mul * 128
    end
end
local function fields(s)
    local out, i = {}, 1
    while i <= #s do
        local key; key, i = readVarint(s, i); if key == nil then break end
        local tag, wire = key // 8, key % 8
        if wire == 0 then local v; v, i = readVarint(s, i); out[tag] = out[tag] or v
        elseif wire == 2 then local n; n, i = readVarint(s, i); if n == nil then break end; out[tag] = out[tag] or s:sub(i, i + n - 1); i = i + n
        elseif wire == 5 then i = i + 4 elseif wire == 1 then i = i + 8 else break end
    end
    return out
end
local function bytesOf(b)
    if b == nil then return '' end
    if type(b) == 'string' then return b end
    local t = {}
    for i = 0, b.Length - 1 do t[#t + 1] = string.char(b[i]) end
    return table.concat(t)
end
M.pbFields, M.pbBytes, M.pbInt = fields, bytesOf, pint -- (dshop1224, end of the file)
-- (voice1205, đợt 18 r52) Settings > Nâng cao > Giọng thông báo always said "Naruto": this client never fills the voice in
-- use at login (field 90 is not read; 使用 only sets PvpPlaySpSoundManager.ninjaAudioInfo). Once a role is in, one silent
-- ZONE_LUA_NINJA_AUDIO_QUERY (50561777) gives the list (id -> ninja, status 2 = in use); a later 使用 (50561778 {1 id})
-- answered ret 0 replaces it (M.sendHooks). FIX.voiceName then names that ninja on the item's desc label (BGMSettingItem(Clone)2/Container/desc).
local function voiceList(s)
    local using, map, i = 0, {}, 1
    while i <= #s do
        local key; key, i = readVarint(s, i); if key == nil then break end
        local tag, wire = key // 8, key % 8
        if wire == 0 then local _; _, i = readVarint(s, i)
        elseif wire == 2 then
            local n; n, i = readVarint(s, i); if n == nil then break end
            if tag == 2 then
                local e = fields(s:sub(i, i + n - 1)); local id = e[1] or 0
                if e[2] then map[id] = e[2] end
                if e[3] == 2 then using = id end
            end
            i = i + n
        elseif wire == 5 then i = i + 4 elseif wire == 1 then i = i + 8 else break end
    end
    return using, map
end
function M.voiceSync(now)
    local st = NARUTO_LOCAL_LOGIN or {}
    if not st.sessionToken then return end
    local lab = M.voiceLabel
    if lab ~= nil then
        local ok, on = pcall(function() return lab.gameObject.activeInHierarchy end)
        if not ok then M.voiceLabel = nil
        elseif on then
            local want = M.voiceText()
            if want and lab.text ~= want then M.ticking = true; pcall(function() lab.text = want end); M.ticking = false end
        end
    end
    if M.voiceTok ~= st.sessionToken then M.voiceTok = st.sessionToken; M.voiceQ = nil; M.voiceAsk = 0; M.voiceTries = 0 end
    if M.voiceQ ~= nil or now < (M.voiceAsk or 0) or (M.voiceTries or 0) >= 30 or not st.sendBytes then return end
    M.voiceAsk = now + 10; M.voiceTries = (M.voiceTries or 0) + 1
    st.sendBytes(50561777, '', function(bytes)
        pcall(function()
            local s = bytesOf(bytes)
            local top = fields(s)
            if (top[1] and fields(top[1])[1] or 0) ~= 0 then return end -- (no role yet: asked again in 10 s)
            M.voiceQ, M.voiceMap = voiceList(s)
        end)
    end, function() end)
end
-- 使用 (50561778 {1 id}) answered ret 0 becomes the voice in use (M.sendHooks, see hook1205 below).
M.sendHooks = M.sendHooks or {}
M.sendHooks[50561778] = function(body, callback)
    local ok, id = pcall(function() return fields(bytesOf(body))[1] or 0 end)
    return function(bytes, ...)
        pcall(function()
            local top = fields(bytesOf(bytes))
            if ok and (top[1] and fields(top[1])[1] or 0) == 0 then M.voiceQ = id end
        end)
        if callback then return callback(bytes, ...) end
    end
end
function M.voiceNow() return M.voiceQ end -- (id 0 = Naruto, the default; 使用 replies update it, see st.sendBytes below)
local function newKey()
    local t = {}
    for i = 1, 16 do t[i] = format('%x', math.random(0, 15)) end
    W.seq = (W.seq or 0) + 1
    return 'c' .. tostring(os.time()) .. '-' .. tostring(W.seq) .. '-' .. table.concat(t)
end
-- topup1128: not enough "$": offer the top-up page (OK opens it signed in, W.openTopup).
function W.askTopup(cents, bal)
    local ok = pcall(function()
        -- pay1212 (5558 12/12): a nil cancel callback threw in KHUtilForLua's Cancel handler (NullReferenceException), so
        -- Hủy / X never closed the box and the game looked frozen; every OK / Cancel box gets a callback for both.
        CS.KH.KHUtilForLua.ShowMsgOKCancel(W.text('askTop', W.fmt(cents), W.fmt(bal)), nil, function() W.openTopup() end, nil, function() end)
    end)
    if not ok then tip(W.text('short', W.fmt(bal))) end
end
-- The confirm box, then the request (command, body builder), then done(ok, url fields).
local function buy(name, cents, command, build, urlTag, done)
    if W.busy then return tip(W.text('busy')) end
    local bal = W.balance or 0
    -- bpbuy1217: a buy that stops here (not enough balance) is a cancel for the caller too (see W.buyDirect)
    if bal < cents then W.askTopup(cents, bal); if done then pcall(done, false, {cancel = '1'}) end; return end
    local shown = W.fmt(cents)
    local sale = W.saleOf(cents)
    if sale then shown = '[ff5a3c]' .. shown .. '[-] [999999][s]' .. W.fmt(sale.orig) .. '[/s][-]' end
    CS.KH.KHUtilForLua.ShowMsgOKCancel(W.text('ask', name, shown, W.fmt(bal), W.fmt(bal - cents)), nil, function()
        if W.busy then return end
        W.busy = true
        local key = newKey()
        local send = state().sendBytes
        if send == nil then W.busy = false; tip(W.text('fail')); if done then pcall(done, false, {}) end; return end
        send(command, build('wallet:' .. key), function(bytes)
            W.busy = false
            local ok, e = pcall(function()
                local top = fields(bytesOf(bytes))
                local ret = top[1] and fields(top[1])[1] or 0
                local u = {}
                for k, v in tostring(top[urlTag] or ''):gmatch('([^&=]+)=([^&]*)') do u[k] = v end
                if tonumber(u.balance) then W.balance = tonumber(u.balance) end
                W.showBalance()
                local good = ret == 0 and u.status == 'ok'
                if good then tip(W.text('ok', W.fmt(W.balance or 0)))
                elseif u.status == 'insufficient' then W.askTopup(cents, W.balance or 0)
                elseif u.status == 'owned' then tip(W.text('owned'))
                elseif u.status == 'soldout' then tip(W.text('soldout'))
                else tip(W.text('fail')) end
                if done then done(good, u) end
            end)
            if not ok then warn('wallet reply', e); tip(W.text('fail')); if done then pcall(done, false, {}) end end
        end, function() W.busy = false; tip(W.text('fail')); if done then pcall(done, false, {}) end end)
    end, nil, function() if done then pcall(done, false, {cancel = '1'}) end end)
end
W.buy = buy
local function word(zh, fallback) local t = translate(zh); return t or (M.zhArt and zh) or fallback end
-- fix46: a paid wallet tier is a finished charge for the game. The native flow (PayOperation.onZonePayedResp) dispatches
-- PayModel.CHARGE_FINISH "finishCharge" on the Payment model's Dispatcher; the pages that listen to it refresh themselves
-- (商城 每月福袋 Shop_Act_7_Main.OnChargeFinish → RUN{7, 4}: today's top-up and the 激活 button; 累充 acts 161/278/293/…).
-- W.charged: sent once more when the 充值 window closes (a page under it ignores the event while it is not active).
function W.chargeFinished()
    local ok, e = pcall(function()
        CS.KH.KHPluginManager.Instance:GetModel('Payment').Dispatcher:dispatchEvent(CS.KH.KHEvent('finishCharge'))
    end)
    if not ok then warn('wallet finishCharge', e) end
end
-- 金币 / 点券 tier (product type 1 / 2) by its amount.
-- d6-1119 (sheet đợt 6: "Đầu gấp đôi" stayed on a tier after its first purchase): the native PayModel keeps the first-charge
-- gifts (MidasPresentLevel / MidasPresentLevelTicket: amount → gift) from ZONE_QUERY_FIRST_CHARGE until the next query. A paid
-- wallet tier drops its entry, marks the model dirty (the next open re-queries) and redraws the tapped tile without the gift.
function W.firstChargeUsed(kind, amount, item)
    pcall(function()
        local model = CS.KH.KHPluginManager.Instance:GetModel('Payment')
        local d = kind == 1 and model.MidasPresentLevel or model.MidasPresentLevelTicket
        if d ~= nil and d:ContainsKey(amount) then d:Remove(amount) end
        model.IsDataDirty = true
    end)
    -- the role has topped up: PlayerEntity.IsFirstRechargeParticipate (the server sends PlayerInfoMsg 47 from the next login)
    pcall(function()
        local p = CS.KH.RemoteModel.Instance.Player
        if not p.IsFirstRechargeParticipate then
            p.IsFirstRechargeParticipate = true
            CS.KH.KHUIManager.Instance:SendMessage('PlayerBarUI', 'IsShowFirstRechargeBtn')
        end
    end)
    if item ~= nil then
        pcall(function()
            if kind == 1 then item:setPayItemInfo(item.IndexNum, item.GoldNum, 0) else item:UpdateContent() end
        end)
    end
end
function W.buyTier(kind, amount, nativeCall, item)
    local function go()
        local it = W.enabled and W.byAmount(kind, amount)
        if not it or not it.cents then
            if W.stopNative('tier', tostring(kind) .. ':' .. tostring(amount)) then return end
            return nativeCall and nativeCall()
        end
        local name = tostring(amount) .. ' ' .. (kind == 1 and word('金币', 'Gold') or word('点券', 'Vouchers'))
        buy(name, it.cents, 51445769, function(pt)
            return pstr(1, pstr(1, it.key) .. pint(2, 1)) .. pstr(8, pt) .. pint(9, kind)
        end, 3, function(good)
            if good then W.charged = true; W.firstChargeUsed(kind, amount, item); W.chargeFinished() end
        end)
    end
    if W.enabled == nil or W.balance == nil then W.refresh(function() go() end) else go() end
end
-- 直购 by its id (DP-<id>); false when the server does not sell it (the caller keeps the native flow).
-- hs46: a hot shop gift (商城 → 限时特惠 忍者特惠 / 通灵兽商店: ShoppingOperation.ShoppingDirectPurchase) comes with DPId 0 and
-- NewDPId = its direct_purchase_id: product 'IDP-<NewDPId>'; the request then carries only the new_id.
-- hs46b: one logcat line per 直购 tap (Unity "NarutoWallet …"): the entry point, the product key, whether the wallet
-- took it (sold / why not), so a tap that falls through to the native flow says why.
function W.log(where, data, ok, handled)
    pcall(function()
        local dp, nid = '?', '?'
        pcall(function() dp = tostring(data.DPId); nid = tostring(data.NewDPId) end)
        UE.Debug.Log('NarutoWallet ' .. tostring(where) .. ' dp=' .. dp .. ' new=' .. nid .. ' enabled=' .. tostring(W.enabled)
            .. ' balance=' .. tostring(W.balance) .. ' why=' .. tostring(W.why) .. ' ok=' .. tostring(ok) .. ' wallet=' .. tostring(handled))
    end)
end
-- bpbuy1217 (owner 17/12, iOS + Android: 忍法帖 "Mua $14.99" opened the confirm box once, then nothing until a restart):
-- the game's Lua buyers (忍法帖 V2 StartBuyDPPay, 小战令, acts 32/380/382 …) set a "DP sending" flag that only their
-- on_buy_dp_callback clears (any result; result ~= 0 shows nothing: no caller sets buy_error_tip). A cancelled box or a
-- short balance never called it back. cancelCode: the code sent back on a cancel (nil = no call, the shop path).
W.CANCEL_CODE = 2
-- sheet 21/12 (忍者特惠 "$" buys: the shards came with no reward window): the 限时特惠 page has no listener of its own for the
-- 直购 award push (the 活动 pages have), so the shop path shows the goods in the game's common reward window.
function W.showItems()
    local list = {}
    for id, n in tostring(W.lastItems or ''):gmatch('(%d+):(%d+)') do list[#list + 1] = tonumber(id); list[#list + 1] = tonumber(n) end
    W.lastItems = nil
    if #list == 0 then return end
    local ok, e = pcall(function() CS.KH.UICommonRewardView.ShowOnlyItemsForLua(list) end)
    if not ok then warn('wallet items', e) end
end
function W.buyDirect(dpId, newId, itemName, callback, cancelCode)
    local n = tonumber(dpId) or 0
    -- hs46c: the hot shop sends NewDPId as "<direct_purchase_id>:<n>" (device: "250000010031:2"); the product and the
    -- request use the id alone.
    if newId ~= nil then newId = string.match(tostring(newId), '^(%d+)') or tostring(newId) end
    local key = n ~= 0 and ('DP-' .. tostring(dpId)) or ((newId ~= nil and tostring(newId) ~= '') and ('IDP-' .. tostring(newId)) or nil)
    local it = W.enabled and key and W.items[key]
    W.why = tostring(key) .. (it and (' cents=' .. tostring(it.cents)) or ' not sold')
    if not it or not it.cents then return false end
    local name = (itemName and itemName ~= '' and (translate(itemName) or itemName)) or key
    buy(W.money(name), it.cents, 51445761, function(pt)
        return (n ~= 0 and pint(1, n) or '') .. pstr(9, pt) .. pstr(10, tostring(newId or ''))
    end, 2, function(ok, u)
        W.lastItems = ok and u.items or nil -- sheet 21/12: "id:count,…" of the goods just granted (W.showItems, the shop pages)
        if callback and u.cancel == nil then pcall(function() callback(ok and 0 or -320447) end)
        elseif callback and cancelCode ~= nil then
            local okC, eC = pcall(function() callback(cancelCode) end)
            if M.diag then M.diag('wallet cancel ' .. tostring(key) .. ' cb=' .. tostring(okC) .. ' ' .. tostring(eC)) end
        end
    end)
    return true
end
-- the balance line in the 充值 window header: a copy of its "理性消费" tip (DescT, right-anchored with the 客服 link), right
-- aligned just left of the 客服 icon, on every tab. (dq1102: VIPLbl is the "V0" bitmap-font label of the VIP panel: a copy
-- there was unreadable and overlapped the progress bar.) One object per window: an earlier copy is reused.
local BAL_X, BAL_W = -373, 124 -- DescT's parent space (px): right edge just left of the 客服 icon, left edge clear of the selected tab (en "Balance: $14.03")
function W.showBalance()
    local view = W.view
    if view == nil or W.balance == nil then return end
    -- (stale1213: a destroyed window / label throws on any field rather than reading nil: the C# exception came every
    -- 5 s in the lobby after the 充值 window was gone)
    if not pcall(function() return view.gameObject.name end) then W.view = nil; W.label = nil; return end
    local okShow, eShow = pcall(function()
        local lab = W.label
        if lab ~= nil and not pcall(function() return lab.gameObject.name end) then lab = nil; W.label = nil end
        if lab == nil then
            local src = view.transform:Find('Stencil/OpenAniContainer/Rightground/DeviceApdaterR/DescT')
            src = src and src:GetComponent(typeof(L))
            if src == nil then
                local all = view.gameObject:GetComponentsInChildren(typeof(L), true)
                for i = 0, all.Length - 1 do if all[i].name == 'DescT' then src = all[i]; break end end
            end
            if src == nil then return end
            local old = src.transform.parent:Find('NarutoWallet')
            if old ~= nil then
                lab = old:GetComponent(typeof(L))
            else
                -- a new label with DescT's look (dq1102: a copy of DescT carried its history in the pack — the 0.3 s
                -- re-layout of the tip and its localize script — and showed the scrolling "理性消费…" tip over the balance)
                local go = UE.GameObject('NarutoWallet')
                go.layer = src.gameObject.layer
                go.transform:SetParent(src.transform.parent, false)
                local lp = src.transform.localPosition
                go.transform.localPosition = UE.Vector3(BAL_X, lp.y, lp.z)
                lab = go:AddComponent(typeof(L))
                for _, f in ipairs({'bitmapFont', 'trueTypeFont', 'fontSize', 'fontStyle', 'color', 'effectStyle', 'effectColor',
                    'effectDistance', 'spacingX', 'depth', 'pivot', 'height'}) do
                    pcall(function() lab[f] = src[f] end)
                end
                lab.overflowMethod = CS.UILabel.Overflow.ShrinkContent
                lab.width = BAL_W
                lab.pivot = CS.UIWidget.Pivot.Right -- (right edge at BAL_X, like DescT)
                go.transform.localPosition = UE.Vector3(BAL_X, lp.y, lp.z)
            end
            W.label = lab
        end
        -- the copy was seen by the pack (OnInit) with DescT's translated tip: its per-label state (M.src: the Chinese it shows,
        -- M.pend / M.relaid: the re-layout 0.3 s later) would put "理性消费…" back over the balance. Forget it.
        pcall(function()
            local id = lab:GetInstanceID()
            for _, t in ipairs({M.src, M.pend, M.relaid, M.last, M.seen2, M.redo}) do if type(t) == 'table' then t[id] = nil end end
        end)
        lab.text = W.text('bal', '[ffcc00]' .. W.fmt(W.balance) .. '[-]')
        W.showTopup(lab)
    end)
    if not okShow then warn('wallet balance line', eShow) end
end
-- topup1128: the 客服 link becomes our "Top up" button; a tap opens our top-up page signed in (W.openTopup).
function W.showTopup(lab)
    local c = lab.transform.parent:Find('OpenPayUrlContainer')
    if c == nil then return end
    -- the 客服 link (OpenPayUrlContainer: Sprite + Label "[u]客服[/u]") becomes "Nạp": gold text without underline, the
    -- 金币 ingot of the tier cards (RechargePanel atlas icon-chongzhi-jinqian1) as its icon, a tap opens our top-up page.
    local lb = c:Find('Label'); lb = lb and lb:GetComponent(typeof(L))
    if lb ~= nil then
        local id = lb:GetInstanceID()
        for _, m in ipairs({M.src, M.pend, M.relaid, M.last, M.seen2, M.redo}) do if type(m) == 'table' then m[id] = nil end end
        lb.text = '[ffcc00]' .. W.text('top') .. '[-]'
    end
    local sp = c:Find('Sprite'); sp = sp and sp:GetComponent(typeof(CS.UISprite))
    local ICON = 'icon-chongzhi-jinqian1'
    if sp ~= nil and sp.spriteName ~= ICON then
        local all = W.view.gameObject:GetComponentsInChildren(typeof(CS.UISprite), true)
        for i = 0, all.Length - 1 do
            local t = all[i]
            if t.spriteName == ICON and t.atlas ~= nil then
                local h = sp.height
                sp.atlas = t.atlas
                sp.spriteName = ICON
                local ok, d = pcall(function() return sp:GetAtlasSprite() end)
                local ratio = (ok and d and d.height > 0) and (d.width / d.height) or 1
                sp.height = h + 4
                sp.width = math.floor((h + 4) * ratio + 0.5)
                break
            end
        end
    end
    -- the label sized to its text (the 客服 label has a fixed width: "チャージ" was cut and its text sat in the middle, far
    -- from the icon), left edge kept; the icon right against the text; the balance line widened up to the icon (room for
    -- "$1,000.99"; the line's left edge stays clear of the selected tab)
    if sp ~= nil and lb ~= nil then
        if W.topLx == nil then
            local x = lb.transform.localPosition.x
            pcall(function() x = x - lb.pivotOffset.x * lb.width end)
            W.topLx = x
        end
        local lx = W.topLx
        pcall(function() lb.overflowMethod = CS.UILabel.Overflow.ResizeFreely end)
        lb.pivot = CS.UIWidget.Pivot.Left
        -- the text may not run into the "理性消费" tip's "!" (BottomTips, centred, its icon ~22 wide): a long word first moves
        -- the whole group left (up to 10, taken from the balance line), then shrinks to the room left
        local bt = lab.transform.parent:Find('BottomTips')
        if bt ~= nil then
            local function room() return math.floor(bt.localPosition.x - 24 - (c.localPosition.x + lx)) end
            local pw = math.ceil(lb.printedSize.x)
            if pw > room() then lx = lx - math.min(pw - room(), 10) end
            if pw > room() and room() > 20 then
                pcall(function() lb.overflowMethod = CS.UILabel.Overflow.ShrinkContent end)
                lb.width = room()
            end
        end
        local lp = lb.transform.localPosition
        lb.transform.localPosition = UE.Vector3(lx, lp.y, lp.z)
        -- the icon against the text (the ingot picture has a transparent margin on its right: it may overlap the box)
        local po = 0.5
        pcall(function() po = sp.pivotOffset.x end)
        local sx = (lx + 3) - (1 - po) * sp.width
        local p = sp.transform.localPosition
        sp.transform.localPosition = UE.Vector3(sx, p.y, p.z)
        local iconLeft = sx - po * sp.width
        local right = c.localPosition.x + iconLeft - 8
        local bp = lab.transform.localPosition
        lab.transform.localPosition = UE.Vector3(right, bp.y, bp.z)
        lab.width = math.floor(right - (BAL_X - BAL_W))
    end
    if c:Find('NarutoTopupHit') == nil then
        local cols = c.gameObject:GetComponentsInChildren(typeof(UE.BoxCollider), true)
        for i = 0, cols.Length - 1 do cols[i].enabled = false end
        local g = UE.GameObject('NarutoTopupHit')
        g.layer = c.gameObject.layer
        g.transform:SetParent(c, false)
        local w = g:AddComponent(typeof(CS.UIWidget))
        w.width = 120; w.height = 44
        pcall(function() w.depth = (lb and lb.depth or 0) + 1 end)
        local box = g:AddComponent(typeof(UE.BoxCollider))
        box.size = UE.Vector3(120, 44, 1)
        g.transform.localPosition = UE.Vector3(22, 0, 0)
        local btn = g:AddComponent(typeof(CS.UIButton))
        btn.tweenTarget = c.gameObject
        pcall(function() local bs = g:AddComponent(typeof(CS.UIButtonScale)); bs.tweenTarget = c end)
        CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function() W.openTopup() end))
    end
    -- the tap area covers the icon and the whole text ("Tambah Nilai" is longer than "CSKH")
    if sp ~= nil and lb ~= nil and W.topLx ~= nil then
        local hit = c:Find('NarutoTopupHit')
        local po = 0.5
        pcall(function() po = sp.pivotOffset.x end)
        local l = sp.transform.localPosition.x - po * sp.width - 6
        local r = lb.transform.localPosition.x + math.min(math.ceil(lb.printedSize.x), lb.width > 0 and lb.width or 999) + 8
        local box = hit:GetComponent(typeof(UE.BoxCollider))
        box.size = UE.Vector3(r - l, 44, 1)
        hit:GetComponent(typeof(CS.UIWidget)).width = math.floor(r - l)
        hit.localPosition = UE.Vector3((l + r) / 2, 0, 0)
    end
end
-- Asks the server for a one-time ticket (GET /local-pay/topup-link) and opens <server>/topup/<lang>/<ticket> in the game's
-- web view (MSDK, portrait: the page is a phone layout); the phone's browser when the web view cannot open.
function W.openTopup()
    if W.topupBusy then return end
    W.topupBusy = true
    getJson('/local-pay/topup-link', function(d)
        W.topupBusy = false
        local ticket = d ~= nil and jget(d, 'ticket')
        if not ticket then tip(W.text('topfail')); return end
        -- the ticket goes in the path: the MSDK web view appends its own query (with its own t=)
        local url = NARUTO_SERVER_URL .. '/' .. tostring(jget(d, 'path') or 'topup') .. '/' .. tostring(M.code or 'en') .. '/' .. tostring(ticket)
        local okWeb = pcall(function()
            CS.KH.GlobalUtils.OpenURL(url, true, CS.GCloud.MSDK.MSDKWebViewOrientation.Portrait)
        end)
        if not okWeb and not pcall(UE.Application.OpenURL, url) then tip(W.text('topfail')) end
        W.topupAt = UE.Time.unscaledTime
    end)
end
local function once(owner, field, key)
    -- one bridge per hotfix field for the process; it calls the current handler W.h[key] (a pack reload replaces it)
    W.bridges = W.bridges or {}
    if W.bridges[key] then return end
    local h
    h = CS.ILRuntime.ILBridge(function(args)
        local function native(fn)
            owner[field] = nil
            local ok, r = pcall(fn)
            owner[field] = h
            if not ok then error(r, 0) end
            return r
        end
        return W.h[key](args, native)
    end)
    owner[field] = h
    W.bridges[key] = h
end
-- sale1214 (owner 14/12: every in-game "$" price -50%; the old price small, struck through and faded just under the new one
-- so the new price stands out). The server charges the lower price (prices: usd_cents) and sends the list price (orig_cents).
-- W.strike(label, orig, cents): a small copy of the price label ("[s]$0.99[/s]", 70% size, lightly faded: owner 15/12 "khó nhìn" at 55% / 0.6) right under it; the price
-- label moves up by half of that line so both stay inside the tile / button. No sale (or orig <= cents) = copy hidden, label
-- back at its place. One copy per label (a child of the label's parent named NarutoOrig<label name>), reused by recycled tiles.
W.basePos = W.basePos or {}
-- owner 15/12: the old price on the same line everywhere; W.UNDER lists labels that need it under the price instead
W.UNDER = {Yuan = true} -- 忍法帖 V2 buttons ("$1.99 Mua"): too narrow for both prices on one line
-- size of the old price against the new one (narrow buttons with a "Buy" word: smaller)
W.SMALL = {Price = 0.6}
W.saleDebug = false
function W.saleOf(cents)
    if (W.sale or 0) <= 0 or cents == nil then return nil end
    for _, it in pairs(W.items) do if it.cents == cents and it.orig and it.orig > cents then return it end end
end
function W.strike(lab, orig, cents, inline)
    local ok, e = pcall(function()
        if lab == nil then return end
        local tr = lab.transform
        local id = lab:GetInstanceID()
        local base = W.basePos[id]
        local name = 'NarutoOrig' .. lab.name
        local ex = tr:Find(name)
        local on = (W.sale or 0) > 0 and orig ~= nil and cents ~= nil and orig > cents
        if not on then
            if ex ~= nil then ex.gameObject:SetActive(false) end
            if base ~= nil then tr.localPosition = base end
            return
        end
        if base == nil then base = tr.localPosition; W.basePos[id] = base end
        local o = ex and ex:GetComponent(typeof(L))
        if o == nil then
            local go = UE.GameObject(name)
            go.layer = lab.gameObject.layer
            go.transform:SetParent(tr, false)
            o = go:AddComponent(typeof(L))
            for _, f in ipairs({'bitmapFont', 'trueTypeFont', 'fontStyle', 'effectStyle', 'spacingX'}) do pcall(function() o[f] = lab[f] end) end
            o.pivot = CS.UIWidget.Pivot.Center
            o.overflowMethod = CS.UILabel.Overflow.ResizeFreely
            o.supportEncoding = true
            pcall(function()
                local oid = o:GetInstanceID()
                for _, t in ipairs({M.src, M.pend, M.relaid, M.last, M.seen2, M.redo}) do if type(t) == 'table' then t[oid] = nil end end
            end)
        end
        o.gameObject:SetActive(true)
        o.depth = lab.depth + 1
        local fs = lab.fontSize
        local small = math.max(13, floor(fs * (W.SMALL[lab.name] or 0.7) + 0.5))
        o.fontSize = small
        local c = lab.color
        o.color = UE.Color(c.r, c.g, c.b, 0.9)
        -- owner 15/12: a light dark outline so the struck price reads on any background
        pcall(function()
            o.effectStyle = CS.UILabel.Effect.Outline
            o.effectColor = UE.Color(0.18, 0.08, 0.02, 0.85)
            o.effectDistance = UE.Vector2(1, 1)
        end)
        o.text = '[s]' .. W.fmt(orig) .. '[/s]'
        local px, py = 0.5, 0.5
        pcall(function() local po = lab.pivotOffset; px, py = po.x, po.y end)
        local h = lab.height
        pcall(function() local ps = lab.printedSize; if ps.y > 0 then h = ps.y end end)
        local cx, cy = (0.5 - px) * lab.width, (0.5 - py) * lab.height
        if o.transform.parent ~= tr then o.transform:SetParent(tr, false) end
        o.transform.localScale = UE.Vector3(1, 1, 1)
        if inline then
            -- owner 15/12 "viết chung 1 dòng": both prices side by side, the pair centred where the price was
            local pw, sw = lab.width, small * 3
            pcall(function() local ps = lab.printedSize; if ps.x > 0 then pw = ps.x end end)
            pcall(function() local ps = o.printedSize; if ps.x > 0 then sw = ps.x end end)
            local gap = floor(small * 0.3 + 0.5)
            -- owner 15/12: the struck old price first, then the new one ("$0.99 $0.49")
            o.transform.localPosition = UE.Vector3(cx - pw * 0.5 - gap - sw * 0.5, cy - (h - small) * 0.3, 0)
            tr.localPosition = UE.Vector3(base.x + (gap + sw) * 0.5 * tr.localScale.x, base.y, base.z)
        else
            -- the copy under the price (narrow buttons with a "Buy" word beside the price); the price moves up half a line
            o.transform.localPosition = UE.Vector3(cx, cy - h * 0.5 - small * 0.4, 0)
            local up = floor(small * 0.5 + 0.5)
            tr.localPosition = UE.Vector3(base.x, base.y + up * tr.localScale.y, base.z)
        end
        if W.saleDebug then
            pcall(UE.Debug.Log, string.format('NarutoSaleDbg %s anch=%s fs=%s h=%s piv=%s base=(%.1f,%.1f) c=(%.1f,%.1f) po=(%.2f,%.2f) now=(%.1f,%.1f) o=(%.1f,%.1f) par=%s',
                lab.name, tostring(lab.isAnchored), tostring(fs), tostring(h), tostring(lab.pivot), base.x, base.y, cx, cy, px, py,
                tr.localPosition.x, tr.localPosition.y, o.transform.localPosition.x, o.transform.localPosition.y, tostring(tr.parent.name)))
        end
    end)
    if not ok then warn('wallet strike', e) end
end
-- a pure price text ("¥25", "[ffcc00]¥98", "98元" goods): the 直购 product on that price, when the sale lowers it
function W.salePure(v)
    if (W.sale or 0) <= 0 or type(v) ~= 'string' or #v > 40 then return nil end
    local bare = gsub(gsub(v, '%[%x%x%x%x%x%x%]', ''), '%[%-%]', '')
    local n = match(bare, '^%s*' .. YEN .. '%s*(%d+%.?%d*)%s*$') or match(bare, '^%s*' .. FYEN .. '%s*(%d+%.?%d*)%s*$')
    n = tonumber(n)
    if n == nil then return nil end
    local fen = round(n * 100)
    for _, it in pairs(W.items) do
        if it.type == 3 and it.fen == fen and it.cents and it.orig and it.orig > it.cents then return it end
    end
end
function W.install()
    if M.code == 'zh' then return end
    local ok, e = pcall(function()
        local Item, Ticket, View, Pay = CS.UIPayItem, CS.UIPayTicketItem, CS.RechargeView, CS.KH.PayOperation
        if Item == nil then Item = CS.KH.UIPayItem end
        if Ticket == nil then Ticket = CS.KH.UIPayTicketItem end
        if View == nil then View = CS.KH.RechargeView end
        xlua.private_accessible(Item); xlua.private_accessible(Ticket); xlua.private_accessible(View); xlua.private_accessible(Pay)
        local function price(item)
            local it = W.byAmount(1, item.GoldNum)
            local c = it and it.cents or (item.RMBNum and item.RMBNum > 0 and W.usd(item.RMBNum * 100))
            if c and item.RMBLbl ~= nil then
                -- (wallet-leftovers-1102: MoneyTypeSpr is the tier's gold-pile picture, not a "¥" sign: the "¥" is part of the
                -- RMBLbl text. Hiding it left the 金币 tiles empty; the sprite is no longer touched.)
                item.RMBLbl.text = W.fmt(c)
                W.strike(item.RMBLbl, it and it.orig, c, not W.UNDER.RMBLbl)
            end
        end
        W.h.itemInfo = function(args, native)
            local item = args[0]
            native(function() item:setPayItemInfo(args[1], args[2], args[3]) end)
            pcall(price, item)
        end
        once(Item, '_setPayItemInfo_3x29', 'itemInfo')
        W.h.itemRmb = function(args, native)
            local item = args[0]
            native(function() item.RMBNum = args[1] end)
            pcall(price, item)
        end
        once(Item, '_set_RMBNum_1x247', 'itemRmb')
        W.h.itemClick = function(args, native)
            local item = args[0]
            W.buyTier(1, item.GoldNum, function() native(function() item:OnClickChargeBtn() end) end, item)
        end
        once(Item, '_OnClickChargeBtn_x', 'itemClick')
        W.h.ticketContent = function(args, native)
            local item = args[0]
            native(function() item:UpdateContent() end)
            pcall(function()
                local it = W.ticketOf(item)
                local c = it and it.cents
                if not c and item.Price ~= nil then
                    local n = match(tostring(item.Price.text), '(%d+%.?%d*)')
                    c = n and W.usd(round(tonumber(n) * 100))
                end
                if c and item.Price ~= nil then item.Price.text = W.fmt(c); W.strike(item.Price, it and it.orig, c, not W.UNDER.Price) end
            end)
        end
        once(Ticket, '_UpdateContent_x', 'ticketContent')
        W.h.ticketClick = function(args, native)
            local item = args[0]
            local amount = item.PayNumber
            pcall(function() local it = W.ticketOf(item); if it then amount = it.amount end end)
            W.buyTier(2, amount, function() native(function() item:OnClickBuyButon() end) end, item)
        end
        once(Ticket, '_OnClickBuyButon_x', 'ticketClick')
        W.h.viewOpen = function(args, native)
            local view = args[0]
            native(function() view:OnOpenWindow() end)
            W.view = view; W.label = nil; W.charged = false
            W.refresh()
        end
        once(View, '_OnOpenWindow_x', 'viewOpen')
        -- fix46: the 充值 window closed after a wallet top-up: "finishCharge" again for the page now shown again
        W.h.viewClose = function(args, native)
            local view = args[0]
            native(function() view:OnCloseWindow() end)
            if W.charged then W.charged = false; W.chargeFinished() end
            -- fcreset1128: the admin can give 首次双倍 back (reset all / one role / monthly); the next open asks the server again
            pcall(function() CS.KH.KHPluginManager.Instance:GetModel('Payment').IsDataDirty = true end)
        end
        -- (only where the game has no hotfix of its own on OnCloseWindow: ours would replace it)
        if W.bridges and W.bridges.viewClose or View._OnCloseWindow_x == nil then once(View, '_OnCloseWindow_x', 'viewClose') end
        W.h.direct = function(args, native)
            local op, data = args[0], args[1]
            local function attempt()
                local ok3, handled = pcall(function()
                    if data == nil or not W.enabled then return false end
                    local cb = data.OnDPCallbacks
                    if M.diag then M.diag('wallet direct ' .. tostring(data.DPId) .. ' cb=' .. type(cb) .. ' ' .. tostring(cb)) end
                    -- (diag1217: a delegate that cannot be called like a function is invoked by name)
                    return W.buyDirect(data.DPId, data.NewDPId, data.ItemName, cb and function(code)
                        local okI, eI = pcall(function() cb(code) end)
                        if not okI then
                            local ok2, e2 = pcall(function() cb:Invoke(code) end)
                            if M.diag then M.diag('wallet cb call ' .. tostring(eI) .. ' invoke=' .. tostring(ok2) .. ' ' .. tostring(e2)) end
                            if not ok2 then error(eI) end
                        end
                    end, W.CANCEL_CODE)
                end)
                W.log('Pay.DirectPurchase', data, ok3, handled)
                if not (ok3 and handled) then
                    local key; pcall(function() key = tostring(data.DPId) .. '/' .. tostring(data.NewDPId) end)
                    if data ~= nil and W.stopNative('direct', key) then return end
                    native(function() op:OnDirectPurchase(data) end)
                end
            end
            if W.enabled == nil or W.balance == nil then W.refresh(attempt) else attempt() end
        end
        once(Pay, '_OnDirectPurchase_1x102', 'direct')
        -- hs46b: 商城 → 限时特惠 (忍者特惠 / 战力特惠 / 通灵兽商店) 直购 enters through ShoppingOperation.ShoppingDirectPurchase
        -- (DataTuple<DirectPurchaseData, shop id>, from NinjaPackShopItemV2.OnClickBuyCallBack and the theme shops). On device
        -- (2026-11-10, 5558) the tap still reached the native Midas check ("支付验证过期…"): the wallet takes it here, before the
        -- Pay plugin; the result goes to the shop's own callback (OnRmbBuyResult_…: "RefreshShop" → the shelf shows 1/3).
        W.h.shopDirect = function(args, native)
            local op, tuple = args[0], args[1]
            local function attempt()
                local data, shop
                local ok3, handled = pcall(function()
                    data = tuple and tuple.Data1; shop = tuple and tuple.Data2
                    if data == nil or not W.enabled then return false end
                    return W.buyDirect(data.DPId, data.NewDPId, data.ItemName, function(code)
                        pcall(function() op:OnRmbBuyResult_ShopDirectPurchaseItemContentView(code, shop) end)
                        if code == 0 then W.showItems() end
                    end)
                end)
                W.log('ShoppingDirectPurchase', data, ok3, handled)
                if not (ok3 and handled) then
                    local key; pcall(function() key = tostring(data.DPId) .. '/' .. tostring(data.NewDPId) end)
                    if data ~= nil and W.stopNative('shopDirect', key) then return end
                    native(function() op:ShoppingDirectPurchase(tuple) end)
                end
            end
            if W.enabled == nil or W.balance == nil then W.refresh(attempt) else attempt() end
        end
        local Shopping = CS.KH.ShoppingOperation
        if Shopping ~= nil then
            xlua.private_accessible(Shopping)
            once(Shopping, '_ShoppingDirectPurchase_1x97', 'shopDirect')
        end
    end)
    if not ok then warn('hook wallet', e) end
    -- d9 (sheet đợt 9, rows 21/26): the 组织 → 日志 cell (UIGuildLogCellItemV2.WriteLogToLabel) cuts the guildConfig format
    -- ("{0}被{1}踢出了组织") into pieces, one UILabel each, so the label hook only saw "被" / "踢出了组织" and left most of them
    -- Chinese. The whole format goes through the pack's template first ("{0} bị {1} đuổi khỏi tổ chức"). The cell is recycled:
    -- labels a shorter line does not use kept the last line's pieces ("加入了组织 5000") — they are emptied first.
    ok, e = pcall(function()
        local Cell = CS.UIGuildLogCellItemV2
        if Cell == nil then Cell = CS.KH and CS.KH.UIGuildLogCellItemV2 end
        if Cell == nil then return end
        xlua.private_accessible(Cell)
        W.h.guildLog = function(args, native)
            local cell, fmt, contents = args[0], args[1], args[2]
            pcall(function()
                local labs = cell.lblLogContents
                if labs ~= nil then for i = 0, labs.Length - 1 do if labs[i] ~= nil then labs[i].text = '' end end end
            end)
            local okT, t = pcall(M.translate, fmt)
            if okT and type(t) == 'string' and t ~= '' then
                local need = {}
                for n in string.gmatch(fmt, '{(%d+)}') do need[n] = true end
                for n in pairs(need) do if not find(t, '{' .. n .. '}', 1, true) then t = nil; break end end
            else t = nil end
            native(function() cell:WriteLogToLabel(t or fmt, contents) end)
        end
        once(Cell, '_WriteLogToLabel_2x107', 'guildLog')
    end)
    if not ok then warn('hook guild log', e) end
    -- (user 17/11) the connection errors of local-transport.lua / local-zone.lua are Vietnamese literals (outside the pack):
    -- shown in the chosen language, without "local"
    M.LIT = {
        ['Không nhận được phản hồi từ máy chủ local. Hãy thử lại.'] = {zh = '未收到服务器响应，请重试。', vi = 'Không nhận được phản hồi từ máy chủ. Hãy thử lại.',
            en = 'No response from the server. Please try again.', ja = 'サーバーから応答がありません。もう一度お試しください。',
            ko = '서버에서 응답이 없습니다. 다시 시도해 주세요.', th = 'ไม่ได้รับการตอบกลับจากเซิร์ฟเวอร์ โปรดลองอีกครั้ง',
            id = 'Tidak ada respons dari server. Silakan coba lagi.', ms = 'Tiada respons daripada pelayan. Sila cuba lagi.',
            pt = 'Sem resposta do servidor. Tente novamente.'},
        ['Máy chủ local chưa hỗ trợ tính năng này.'] = {zh = '服务器暂不支持此功能。', vi = 'Máy chủ chưa hỗ trợ tính năng này.',
            en = 'This feature is not available yet.', ja = 'この機能はまだ利用できません。', ko = '이 기능은 아직 지원되지 않습니다.',
            th = 'ฟีเจอร์นี้ยังไม่พร้อมใช้งาน', id = 'Fitur ini belum tersedia.', ms = 'Ciri ini belum tersedia.',
            pt = 'Este recurso ainda não está disponível.'},
        ['Game chưa xử lý được phản hồi của máy chủ local.'] = {zh = '无法处理服务器响应。', vi = 'Game chưa xử lý được phản hồi của máy chủ.',
            en = 'The game could not process the server response.', ja = 'サーバーの応答を処理できませんでした。',
            ko = '서버 응답을 처리하지 못했습니다.', th = 'เกมไม่สามารถประมวลผลการตอบกลับจากเซิร์ฟเวอร์ได้',
            id = 'Game tidak dapat memproses respons server.', ms = 'Permainan tidak dapat memproses respons pelayan.',
            pt = 'O jogo não conseguiu processar a resposta do servidor.'},
        ['Không kết nối được máy chủ local. Hãy thử đăng nhập lại.'] = {zh = '无法连接服务器，请重新登录。',
            vi = 'Không kết nối được máy chủ. Hãy thử đăng nhập lại.', en = 'Cannot connect to the server. Please log in again.',
            ja = 'サーバーに接続できません。再度ログインしてください。', ko = '서버에 연결할 수 없습니다. 다시 로그인해 주세요.',
            th = 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้ โปรดเข้าสู่ระบบอีกครั้ง', id = 'Tidak dapat terhubung ke server. Silakan masuk lagi.',
            ms = 'Tidak dapat bersambung ke pelayan. Sila log masuk semula.', pt = 'Não foi possível conectar ao servidor. Entre novamente.'},
        ['Không kết nối được máy chủ local.'] = {zh = '无法连接服务器。', vi = 'Không kết nối được máy chủ.',
            en = 'Cannot connect to the server.', ja = 'サーバーに接続できません。', ko = '서버에 연결할 수 없습니다.',
            th = 'ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้', id = 'Tidak dapat terhubung ke server.', ms = 'Tidak dapat bersambung ke pelayan.',
            pt = 'Não foi possível conectar ao servidor.'},
        ['Không tải được danh sách server local. Hãy thử đăng nhập lại.'] = {zh = '无法加载服务器列表，请重新登录。',
            vi = 'Không tải được danh sách máy chủ. Hãy thử đăng nhập lại.', en = 'Cannot load the server list. Please log in again.',
            ja = 'サーバーリストを読み込めません。再度ログインしてください。', ko = '서버 목록을 불러올 수 없습니다. 다시 로그인해 주세요.',
            th = 'ไม่สามารถโหลดรายชื่อเซิร์ฟเวอร์ได้ โปรดเข้าสู่ระบบอีกครั้ง', id = 'Tidak dapat memuat daftar server. Silakan masuk lagi.',
            ms = 'Tidak dapat memuatkan senarai pelayan. Sila log masuk semula.', pt = 'Não foi possível carregar a lista de servidores. Entre novamente.'},
    }
    -- (17/11) local-apk-update.lua's in-game APK update prompts carry en / vi / zh only (it lives in the Lua bundle, which
    -- changes only with a patch): the other languages get its English texts swapped here, in the text setter (M.apkText).
    M.APK_T = {
        zh = {new = 'Shinobi %s 已发布。现在下载并安装（%d MB）？', get = '下载',
            prog = '正在下载 Shinobi %s\n%d / %d MB\n请等待下载完成。', hide = '隐藏',
            done = 'Shinobi %s 已下载完成。现在安装？账号和数据会保留。', inst = '安装',
            fail = '下载或安装失败，打开下载页面？', open = '打开'},
        ja = {new = 'Shinobi %s が利用可能です。今すぐダウンロードしてインストールしますか（%d MB）？', get = 'ダウンロード',
            prog = 'Shinobi %s をダウンロード中\n%d / %d MB\n完了するまでお待ちください。', hide = '隠す',
            done = 'Shinobi %s の準備ができました。今すぐインストールしますか？アカウントとデータは保持されます。', inst = 'インストール',
            fail = 'ダウンロードまたはインストールに失敗しました。ダウンロードページを開きますか？', open = '開く'},
        ko = {new = 'Shinobi %s 버전이 나왔습니다. 지금 다운로드하여 설치할까요(%d MB)?', get = '다운로드',
            prog = 'Shinobi %s 다운로드 중\n%d / %d MB\n완료될 때까지 기다려 주세요.', hide = '숨기기',
            done = 'Shinobi %s 준비가 완료되었습니다. 지금 설치할까요? 계정과 데이터는 유지됩니다.', inst = '설치',
            fail = '다운로드 또는 설치에 실패했습니다. 다운로드 페이지를 열까요?', open = '열기'},
        th = {new = 'Shinobi %s พร้อมแล้ว ดาวน์โหลดและติดตั้งเลยไหม (%d MB)?', get = 'ดาวน์โหลด',
            prog = 'กำลังดาวน์โหลด Shinobi %s\n%d / %d MB\nโปรดรอจนกว่าจะเสร็จ', hide = 'ซ่อน',
            done = 'ดาวน์โหลด Shinobi %s เสร็จแล้ว ติดตั้งเลยไหม? บัญชีและข้อมูลจะยังอยู่ครบ', inst = 'ติดตั้ง',
            fail = 'ดาวน์โหลดหรือติดตั้งไม่สำเร็จ เปิดหน้าดาวน์โหลดไหม?', open = 'เปิด'},
        id = {new = 'Shinobi %s tersedia. Unduh dan pasang sekarang (%d MB)?', get = 'Unduh',
            prog = 'Mengunduh Shinobi %s\n%d / %d MB\nHarap tunggu hingga selesai.', hide = 'Sembunyikan',
            done = 'Shinobi %s siap. Pasang sekarang? Akun dan data tetap aman.', inst = 'Pasang',
            fail = 'Unduhan atau pemasangan gagal. Buka halaman unduhan?', open = 'Buka'},
        ms = {new = 'Shinobi %s sudah tersedia. Muat turun dan pasang sekarang (%d MB)?', get = 'Muat Turun',
            prog = 'Memuat turun Shinobi %s\n%d / %d MB\nSila tunggu sehingga selesai.', hide = 'Sembunyi',
            done = 'Shinobi %s sudah sedia. Pasang sekarang? Akaun dan data anda kekal.', inst = 'Pasang',
            fail = 'Muat turun atau pemasangan gagal. Buka halaman muat turun?', open = 'Buka'},
        pt = {new = 'Shinobi %s disponível. Baixar e instalar agora (%d MB)?', get = 'Baixar',
            prog = 'Baixando Shinobi %s\n%d / %d MB\nAguarde até terminar.', hide = 'Ocultar',
            done = 'Shinobi %s está pronto. Instalar agora? Sua conta e dados serão mantidos.', inst = 'Instalar',
            fail = 'Falha ao baixar ou instalar. Abrir a página de download?', open = 'Abrir'},
    }
    -- the English prompts as patterns (%s / %d of the Lua table) and the button words, exact
    M.APK_EN = {new = 'Shinobi %s is available. Download and install it now (%d MB)?',
        prog = 'Downloading Shinobi %s\n%d / %d MB\nPlease wait until it finishes.',
        done = 'Shinobi %s is ready. Install now? Your account and data are kept.',
        fail = 'Download or install failed. Open the download page?',
        get = 'Download', hide = 'Hide', inst = 'Install', open = 'Open'}
    function M.apkText(v)
        local tt = M.APK_T[M.tc]
        if tt == nil or #v > 200 or not find(v, '^[%w%s%p]*$') then return nil end
        M.apkPat = M.apkPat or {}
        for k, en in pairs(M.APK_EN) do
            local pat = M.apkPat[k]
            if pat == nil then
                pat = '^' .. gsub(gsub(gsub(en, '[%(%)%.%?%[%]%-%+%*%^%$]', '%%%0'), '%%s', '(.-)'), '%%d', '(%%d+)') .. '$'
                M.apkPat[k] = pat
            end
            local caps = {match(v, pat)}
            if caps[1] ~= nil or v == en then
                local ok, out = pcall(format, tt[k], table.unpack(caps))
                if ok then return out end
            end
        end
    end
    -- the label text setter: a game text holding a "¥" price without Chinese ("¥25", "￥198") is shown in "$"
    -- (texts with Chinese are translated first; their translation holds the "¥" marker, M.adj below converts it).
    -- sale1214: the setter's body lives in W.setText (the hook itself is installed once per process and W survives a pack
    -- reload: a new pack's code now applies at once instead of after the next game start)
    function W.setText(args, inner)
        local v = args[1]
        local lt = type(v) == 'string' and M.LIT and M.LIT[v]
        if lt then v = lt[M.tc] or lt.en or v; args[1] = v end
        if not lt and type(v) == 'string' and M.APK_T and M.APK_T[M.tc] then
            local at = M.apkText(v)
            if at then v = at; args[1] = v end
        end
        -- d10-317: shop goods priced "98" + yuan sign (Manda/Nue) carry Chinese only in the unit: show the "$" price.
        if M.active and type(v) == 'string' and #v < 60 and find(v, '%d\229\133\131') then
            local s2 = gsub(v, '(%d+%.?%d*)\229\133\131', YEN .. '%1')
            if not find(s2, '[\228-\233]') then v = s2; args[1] = v end
        end
        local sold, money
        if M.active and type(v) == 'string' and (find(v, YEN, 1, true) or find(v, FYEN, 1, true)) and not find(v, '[\228-\233]') then
            sold = W.salePure(v); money = true
            args[1] = sold and (gsub(v, '[' .. YEN .. FYEN .. ']+%s*%d+%.?%d*', W.fmt(sold.cents), 1)) or W.money(v)
            if sold and W.saleDebug then pcall(UE.Debug.Log, 'NarutoSale ' .. tostring(args[0].name) .. ' ' .. tostring(v) .. ' -> ' .. tostring(args[1])) end
        end
        -- (dq1102: DoHook is params object[]: passing args itself wrapped it in a 1-element array and LocalLang's
        -- onSetText threw "index out of range i=1, array.Length=1" on every label; pass the 2 elements.)
        local r = inner:DoHook(args[0], args[1])
        if sold then W.strike(args[0], sold.orig, sold.cents, not W.UNDER[args[0].name])
        elseif money and next(W.basePos) ~= nil and W.basePos[args[0]:GetInstanceID()] ~= nil then W.strike(args[0], nil, nil) end
        return r
    end
    if not W.textHooked and hooks.set then
        local ok2, e2 = pcall(function()
            local inner = hooks.set
            local mine = CS.ILRuntime.ILBridge(function(args)
                return W.setText(args, inner)
            end)
            hooks.set = mine
            L._set_text_1x200 = mine
            W.textHooked = true
        end)
        if not ok2 then warn('hook wallet text', e2) end
    end
end
-- translations: the "¥N" marker becomes the "$" price before the label is laid out
local adj1 = M.adj
function M.adj(label, zh, tr)
    if type(tr) == 'string' then
        -- fix46: 每月福袋 "今日充值:[ffcc00]25/50元" (Shop_Act_7_Main.UpdateContent: rmb/10 / bigpack_price/10, both 元); the
        -- translations mark only the threshold ("…[ffcc00]{0}/¥{1}"): mark today's top-up too → "$3.99/$7.99".
        if type(zh) == 'string' and find(zh, '今日充值', 1, true) then tr = (gsub(tr, '%](%d+)/' .. YEN, ']' .. YEN .. '%1/' .. YEN, 1)) end
        -- bpsale1217 (owner 17/12: 忍法帖 "激活25元忍法帖将错过" popup showed "Mua $3.99 / Mua $29.99" beside the $1.99 / $14.99
        -- buttons): a short buy / activate text (购买 / 激活 / 直购, not a task line with 次) carries the 直购 price through its
        -- translation, so W.salePure never saw it; its "¥N" now shows the sale price like the pure price labels.
        if (W.sale or 0) > 0 and type(zh) == 'string' and #zh <= 60 and not find(zh, '次', 1, true)
            and (find(zh, '购买', 1, true) or find(zh, '激活', 1, true) or find(zh, '直购', 1, true)) then
            for _, y in ipairs({YEN, FYEN}) do
                tr = gsub(tr, y .. '%s*(%d+%.?%d*)', function(n)
                    local sold = W.salePure(YEN .. n)
                    return sold and W.fmt(sold.cents) or nil
                end)
            end
        end
        tr = W.money(tr, type(zh) == 'string' and find(zh, '原价', 1, true) ~= nil)
    end
    return adj1(label, zh, tr)
end
W.install()
-- tip1203 (sheet đợt 14 row 1): the 装扮大厅 "?" tip (UIActivityTipView) showed its title only: showTipView left the
-- body label at y=170 (top pivot) while the scroll panel clips y -48..6, so the text sat outside the panel. After the
-- native layout, a body label above its panel's clip region is moved to the region's top.
pcall(function()
    local V = CS.UIActivityTipView
    if V == nil then return end
    xlua.private_accessible(V)
    W.h.tipView = function(args, native)
        local view = args[0]
        native(function() view:showTipView(args[1], args[2]) end)
        W.tipWatch = {view = view, till = UE.Time.unscaledTime + 1.5}
        W.tipFix()
    end
    -- (the game may lay the scroll panel out after showTipView: checked again every frame for 1.5 s, M.tick below)
    function W.tipFix()
        local t = W.tipWatch
        if t == nil then return end
        if UE.Time.unscaledTime > t.till then W.tipWatch = nil; return end
        local ok2, e2 = pcall(function()
            local view = t.view
            local l, p, bg, head = view.lblContent, view.lblScroll, view.BgSprite, view.lblTitle
            if l == nil or p == nil then return end
            local r = p.baseClipRegion
            -- a paragraph taller than its panel (a translation longer than the Chinese the game measured) grows the frame
            -- downwards: background, clip region and paragraph keep their top
            local d = l.height - r.w
            if bg ~= nil and d > 1 and d < 400 then
                local bp = bg.transform.localPosition
                bg.height = bg.height + math.ceil(d); bp.y = bp.y - math.ceil(d) / 2; bg.transform.localPosition = bp
                r.y = r.y - math.ceil(d) / 2; r.w = r.w + math.ceil(d); p.baseClipRegion = r
            end
            local top = r.y + r.w / 2 + p.clipOffset.y
            local v = l.transform.localPosition
            -- dot30 r130 (sheet đợt 30, the 佩恩入侵 rules "?" with an empty band under the title; the original starts the
            -- paragraph at the panel top): a top-pivot paragraph left below the panel top goes up to it as well
            local tp = l.pivot == PV.Top or l.pivot == PV.TopLeft or l.pivot == PV.TopRight
            if v.y > top + 1 then v.y = top; l.transform.localPosition = v
            elseif tp and v.y < top - 10 then v.y = top - 6; l.transform.localPosition = v end -- (6 px: the first line's top was clipped)
            -- the title: centred in the band between the frame's top and the divider. It is anchored (OnUpdate) to the
            -- background's top; the game set the offsets from its own measure (ms: 114..138, the title 114 px above
            -- the frame, invisible) -> offsets for the band's middle.
            local split = head ~= nil and head.transform.parent:Find('Spilt')
            if bg ~= nil and split and head.isAnchored and head.topAnchor ~= nil and head.bottomAnchor ~= nil then
                local band = bg.transform.localPosition.y + bg.height / 2 - split.localPosition.y
                local mid = -band / 2
                local hh = head.height / 2
                if math.abs(head.topAnchor.absolute - (mid + hh)) > 1 or math.abs(head.bottomAnchor.absolute - (mid - hh)) > 1 then
                    head.topAnchor.absolute = math.floor(mid + hh + 0.5); head.bottomAnchor.absolute = math.floor(mid - hh + 0.5)
                    head:UpdateAnchors()
                end
            end
        end)
        if not ok2 then warn('tip view', e2); W.tipWatch = nil end
    end
    once(V, '_showTipView_2x43', 'tipView')
    local tick1 = M.tick
    function M.tick() tick1(); if W.tipWatch then W.tipFix() end end
end)
if W.enabled == nil and NARUTO_SERVER_URL ~= nil and state().sessionToken then pcall(W.refresh) end
end
-- 2026-11-02 (qa-1102b): typewriter dialogs. Act_1086_GuildBase (庆典马场 guide girl) types its line one character at a
-- time with ContentLb.text = ContentLb.text .. word; the getter returns our translation, so the game built
-- "Một马当先，马到成功！…" (translation of 一 + the rest in Chinese, never matched). A text that extends the label's shown
-- text, where the shown text (or the Chinese behind it, M.rev) plus the new part is the start of a known typewriter
-- line, is replaced by that whole line: the label shows the full translation at once and stays so while it "types".
do
local TW = {
    "一马当先，马到成功！真想和更多小马成为好朋友啊~我们去野外看看吧！",
    "在野外挑战中，完成任务后，就能遇见新的小马了！",
    "不好！马上就要撞上前面的小马了！点击变道按钮避开吧~",
    "一直骑同一匹小马，它可能会不耐烦哦~      可以换到同一条道上距离较近的其他小马身上",
    "太棒啦！任务已经完成了！                          马上就要遇见新的小马了~",
    "新的小马出现了！我们去找它吧~",
    "新的小马需要跟我们熟悉一段时间才能成为朋友，在它身上多呆一会儿吧~",
    "有了新伙伴的加入，庆典马场可以升级啦！",
    "装修升级，马场即将焕然一新！",
    "消耗挑战券，收集更多的小马伙伴，让庆典马\t场更加热闹吧~",
}
local TWset = {}
for _, z in ipairs(TW) do TWset[z] = true end
-- (the appended piece may be full-width punctuation "，！" (lead byte EF) or "~": a label of a line being typed keeps
-- M.twOf[label] = its line, so a piece that is part of that line keeps the whole line whatever the shown text is)
M.twOf = M.twOf or {}
-- ev1221 (21/12, act 949 木叶村 and every ActCommonDialogue): the dialogue window types its line the same way. The game calls
-- table.tostring(node) with each new KHMiniGameDialogueNode just before it types it, so the node's line is noted here
-- (the last few only) and shown whole in the translation from its first character on.
M.dlg = M.dlg or {}
M.dlgNote = function(node)
    local function add(f)
        local ok, z = pcall(f)
        if not ok or type(z) ~= 'string' or z == '' then return end
        z = gsub(z, '\\n', '\n')
        if TWset[z] then for i = #M.dlg, 1, -1 do if M.dlg[i] == z then table.remove(M.dlg, i) end end end
        TWset[z] = true; M.dlg[#M.dlg + 1] = z
        if #M.dlg > 6 then local old = table.remove(M.dlg, 1); TWset[old] = nil end
    end
    add(function() return node.dialogue.content end)
    add(function() return node.dialogue.baseDialogue.content end)
end
M.dlgInstall = function()
    if M.dlgHooked or type(table.tostring) ~= 'function' then return end
    local inner = table.tostring
    table.tostring = function(t, ...)
        local k = type(t)

        if M.active and (k == 'userdata' or k == 'table') then pcall(M.dlgNote, t) end
        return inner(t, ...)
    end
    M.dlgHooked = true
end
M.dlgInstall()
if M.tick then
    local tick0 = M.tick
    function M.tick() tick0(); if not M.dlgHooked then M.dlgInstall() end end
end
local function twLine(cur, v, id, label)
    if TWset[v] then return v end -- a whole line set at once (OnEntityEnable / ShowAllContent / a new line)
    local Z0 = id and M.twOf[id]
    if #M.dlg > 0 then
        if cur == nil or cur == '' then
            for i = #M.dlg, 1, -1 do
                if #v < #M.dlg[i] and sub(M.dlg[i], 1, #v) == v and match(tostring(label.name), '^Lb_') then return M.dlg[i] end
            end
        elseif Z0 and #v > #cur and sub(v, 1, #cur) == cur and find(Z0, sub(v, #cur + 1), 1, true) then return Z0 end
    end
    -- (only a typed piece after our shown translation: a text that starts in Chinese is a new text, never the old line)
    if Z0 and not find(v, '^[\227-\239]') then
        local tail = match(v, '[\227-\239][\128-\191][\128-\191]$') or match(v, '[~ ]$')
        if tail and find(Z0, tail, 1, true) then return Z0 end
    end
    -- (ev1221 22/12: the first line after the window is created: the label's own OnInit runs between two typed pieces and the
    -- line kept for it is lost, "<translation>……最近…" stayed on screen: the shown translation of a noted line + its rest)
    if #M.dlg > 0 and match(tostring(label.name), '^Lb_') then
        local p = find(v, '[\228-\233][\128-\191][\128-\191]')
        for i = #M.dlg, 1, -1 do
            local Z = M.dlg[i]
            local okT, t = pcall(M.translate, Z)
            if okT and type(t) == 'string' and t ~= '' and t ~= Z then
                if #v > #t and sub(v, 1, #t) == t and find(Z, sub(v, #t + 1), 1, true) then return Z end
                if p and p > 12 and sub(v, 1, 12) == sub(t, 1, 12) and find(Z, sub(v, p), 1, true) then return Z end
            end
        end
    end
    if cur == nil or cur == '' or #v <= #cur or sub(v, 1, #cur) ~= cur then return nil end
    local z = M.rev[cur] or cur
    if TWset[z] then return z end
    local zz = z .. sub(v, #cur + 1)
    for _, Z in ipairs(TW) do
        if #zz <= #Z and sub(Z, 1, #zz) == zz then return Z end
    end
    if match(tostring(label.name), '^Lb_') then -- a dialogue line opening with "……" or Latin: its first Chinese piece
        for i = #M.dlg, 1, -1 do
            if #zz <= #M.dlg[i] and sub(M.dlg[i], 1, #zz) == zz then return M.dlg[i] end
        end
    end
end
-- (the body is M.twSet, so a pack loaded later in the same run replaces it)
M.twSet = function(label, v)
            if M.active and type(v) == 'string' and (next(M.twOf) ~= nil or find(v, '[\227-\239]')) then
                local okid, id = pcall(K, label)
                id = okid and id or nil
                if find(v, '[\227-\239]') or (id and M.twOf[id] and v ~= '') then
                    local ok, cur = pcall(function() return label.mText end)
                    local z = ok and twLine(cur, v, id, label)
                    if z then v = z; if id then M.twOf[id] = z end elseif id then M.twOf[id] = nil end
                elseif id and M.twOf[id] then M.twOf[id] = nil end
            end
            return v
end
if not M.twHooked and hooks.set then
    local ok2, e2 = pcall(function()
        local inner = hooks.set
        local mine = CS.ILRuntime.ILBridge(function(args)
            local label, v = args[0], args[1]
            local okv, nv = pcall(M.twSet, label, v)
            return inner:DoHook(label, okv and nv or v)
        end)
        hooks.set = mine
        L._set_text_1x200 = mine
        M.twHooked = true
    end)
    if not ok2 then warn('hook typewriter', e2) end
end
-- dot28 r18 (09/12, tester: Phụ Kiện — after 强化 and back, the equipped slot names AE1..AE6 showed 传说坚毅耳环…):
-- the game writes those names again without the hooked text setter (the first time OnInit translated them), so the
-- raw Chinese stays. The slot name labels seen by M.fixOf are kept; once a second, one showing Chinese is set again
-- through the hook (its M.last dropped first), which translates it.
do
    M.aeNames = M.aeNames or {}
    local fixOf0 = M.fixOf
    function M.fixOf(label, zh)
        pcall(function()
            local p = label.transform.parent
            local g = p and p.parent
            if label.name == 'Name' and p and find(p.name, '^AE%d$') and g and g.name == 'Accessories' then M.aeNames[K(label)] = label end
        end)
        return fixOf0(label, zh)
    end
    local xt0, nextAE = M.xtick, 0
    function M.xtick(now)
        xt0(now)
        if now >= nextAE and next(M.aeNames) ~= nil then
            nextAE = now + 1
            for id, l in pairs(M.aeNames) do
                local ok, gone = pcall(function()
                    if l == nil or l:Equals(nil) then return true end
                    if not l.gameObject.activeInHierarchy then return false end
                    local m = l.mText
                    if type(m) == 'string' and M.rev[m] == nil and find(m, '[\228-\233][\128-\191][\128-\191]') then M.last[id] = nil; l.text = m end
                    return false
                end)
                if not ok or gone then M.aeNames[id] = nil end
            end
        end
    end
end
-- (d33 r57, 12/12: act 49 纲手的挑战 dice wheel, Act_49(Clone)/…/Items/Item/Label "2点".."12点": the points of the dice
-- roll, not hours; the template {0}点 = "{0} giờ" made them "2 giờ". Vertical 54 px label: font 18 -> 15 so "12 điểm" fits.)
do
    local PTS = {vi = 'điểm', en = 'pts', th = 'แต้ม', id = 'poin', ms = 'mata', pt = 'pts', ja = '点', ko = '점'}
    local dice = {pre = function(label, zh)
        if M.zhArt then return nil end -- (cn1221b: cn keeps the original "2点")
        local n = match(zh, '^(%d+)点$')
        if not n then return nil end
        pcall(function() if label.fontSize > 15 then label.fontSize = 15 end end)
        return n .. (M.loaded == 'ja' and '' or ' ') .. (PTS[M.loaded] or 'pts')
    end}
    local fixOf0 = M.fixOf
    function M.fixOf(label, zh)
        local hit = false
        if label.name == 'Label' and type(zh) == 'string' and find(zh, '^%d+点$') then
            pcall(function()
                local p = label.transform.parent
                if not (p and p.name == 'Item' and p.parent and p.parent.name == 'Items') then return end
                local t, n = p.parent, 0
                while t and n < 6 do
                    if t.name == 'Act_49(Clone)' then hit = true; return end
                    t = t.parent; n = n + 1
                end
            end)
        end
        if hit then return dice end
        return fixOf0(label, zh)
    end
end
-- (d33 r217, 12/12: 备战 Sảnh chuẩn bị → Bí kíp: after a tap the grid re-binds and some scroll names (SkillLvl under
-- SecretScrollItemYuan, e.g. 返手里剑 土柱爆) show the Chinese again; the game's next set of the same text was skipped by
-- M.last. Every second a visible scroll-name label still showing Chinese is set again so the hook translates it.)
do
    M.ssNames = M.ssNames or {}
    local fixOf0 = M.fixOf
    function M.fixOf(label, zh)
        pcall(function()
            if label.name ~= 'SkillLvl' then return end
            local t, n = label.transform.parent, 0
            while t and n < 4 do
                if find(t.name, '^SecretScrollItem') then M.ssNames[K(label)] = label; return end
                t = t.parent; n = n + 1
            end
        end)
        return fixOf0(label, zh)
    end
    local xt0, nextSS = M.xtick, 0
    function M.xtick(now)
        xt0(now)
        if now >= nextSS and next(M.ssNames) ~= nil then
            nextSS = now + 1
            for id, l in pairs(M.ssNames) do
                local ok, gone = pcall(function()
                    if l == nil or l:Equals(nil) then return true end
                    if not l.gameObject.activeInHierarchy then return false end
                    local m = l.mText
                    if type(m) == 'string' and M.rev[m] == nil and find(m, '[\228-\233][\128-\191][\128-\191]') then M.last[id] = nil; l.text = m end
                    return false
                end)
                if not ok or gone then M.ssNames[id] = nil end
            end
        end
    end
end
-- perf1212 (user 12/12: "lag hơn bản gốc, fps không bằng"): the game sets some labels again every frame with the same text
-- (lobby bubble countdown ScaleContainer/Time + Label ~100 sets/s, version number on the login screen ~50/s). The set_text
-- hook already ignores a repeat (M.last), but only after crossing the bridge and reading the label's name and id. A repeat
-- of the text this label last got (same label object, M.last still holding it) now returns at once. Every write into
-- M.last goes through a proxy that forgets those repeats whenever an entry is cleared or replaced, and M.refresh()'s new
-- table is wrapped again, so a text the hook would have laid out again (language change, a reopened view) still is.
if not M.fastSet and hooks.set then
    pcall(function()
        local inner = hooks.set
        local seen = setmetatable({}, {__mode = 'k'})
        local back, proxy, inHook = {}, nil, false
        local function wrap()
            back = M.last or {}
            proxy = setmetatable({}, {
                __index = function(_, k) return back[k] end,
                __newindex = function(_, k, v)
                    -- (the hook's own update of the label it is setting is followed below; any other change forgets all)
                    if back[k] ~= nil and back[k] ~= v and (v == nil or not inHook) then for o in pairs(seen) do seen[o] = nil end end
                    back[k] = v
                end,
                __pairs = function() return next, back, nil end,
            })
            M.last = proxy
        end
        wrap()
        local fast = CS.ILRuntime.ILBridge(function(args)
            local l, v = args[0], args[1]
            if M.last ~= proxy then
                for o in pairs(seen) do seen[o] = nil end
                wrap()
            end
            local plain = v ~= nil and M.active and not M.ticking
            if plain and seen[l] == v then return end
            inHook = true
            local okH, r = pcall(inner.DoHook, inner, l, v)
            inHook = false
            if not okH then seen[l] = nil; error(r, 0) end
            if plain then
                local ok, i = pcall(K, l)
                if ok and back[i] == v then seen[l] = v else seen[l] = nil end
            end
            return r
        end)
        hooks.set = fast
        L._set_text_1x200 = fast
        M.fastSet = true
    end)
end
-- (naruto-prof.txt: the whole label setter timed, our layout included)
if M.prof and not M.profHooked and hooks.set then
    pcall(function()
        local inner = hooks.set
        local by, nextBy = {}, 0
        local mine = CS.ILRuntime.ILBridge(function(args)
            local t0 = M.pnow()
            local r = inner:DoHook(args[0], args[1])
            M.pt('setText', t0)
            -- (perf1212: which labels are set most, "NarutoProfBy parent/name=calls", top 12 every 10 s)
            local okBy, eBy = pcall(function()
                local l = args[0]
                local k = (l.transform.parent and l.transform.parent.name or '') .. '/' .. l.name
                by[k] = (by[k] or 0) + 1
                if t0 > nextBy then
                    nextBy = t0 + 10
                    local arr = {}
                    for n, c in pairs(by) do arr[#arr + 1] = {n, c} end
                    table.sort(arr, function(a, b) return a[2] > b[2] end)
                    local s = {}
                    for i = 1, math.min(12, #arr) do s[i] = arr[i][1] .. '=' .. arr[i][2] end
                    UE.Debug.Log('NarutoProfBy ' .. table.concat(s, ' '))
                    by = {}
                end
            end)
            if not okBy and not M.byErr then M.byErr = true; UE.Debug.Log('NarutoProfBy err ' .. tostring(eBy)) end
            return r
        end)
        hooks.set = mine
        L._set_text_1x200 = mine
        M.profHooked = true
    end)
end
end

-- topup1128: back from the top-up page (the web view pauses the game: a gap in realtimeSinceStartup between two frames),
-- the 充值 window asks the server for the "$" balance again. Only within 30 minutes of opening the page.
do
    local tick0, last = M.tick, nil
    M.tick = function(...)
        local W = M.wallet
        if W and W.topupAt then
            local now = UE.Time.realtimeSinceStartup
            if last and now - last > 1.5 and W.view ~= nil and W.refresh then pcall(W.refresh) end
            last = now
            if UE.Time.unscaledTime - W.topupAt > 1800 then W.topupAt = nil; last = nil end
        end
        if tick0 then return tick0(...) end
    end
end

-- 2026-11-06 (user: Settings tabs missing entries): ReviewStateLoader fetches a remote "under review" state; when it is on,
-- DefineExt.isReview makes the game hide features all over the UI (the store-review mode). This game has no store review, so
-- it stays off. The load is asynchronous and has no hook, hence the check in the per-frame tick.
-- (M.tick is defined anew by every load of this file, so it is wrapped on every load.)
do
    local tick0, nextReview, D = M.tick, 0, CS.KH.DefineExt
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextReview then
            nextReview = now + 0.25
            local ok, on = pcall(function() return D.isReview end)
            if ok and on then
                D.isReview = false
                UE.Debug.Log('NarutoReview off')
            end
            -- (guide1106) 忍界指引: the fixed main.lua of the released APK swallows the reply of 51384432 when the callback is the
            -- lobby's own function (found by its line numbers). A wrapper closure is another function, so the reply reaches the view.
            pcall(function()
                local m = LuaNetworkManager.Instance
                local cur = m.LuaNetRequire
                if cur ~= nil and cur ~= M.sysTipsReq then
                    M.sysTipsReq = function(cmd, proto, callback, ...)
                        if cmd == 51384432 and callback ~= nil then
                            local cb = callback
                            callback = function(...) return cb(...) end
                        end
                        return cur(cmd, proto, callback, ...)
                    end
                    m.LuaNetRequire = M.sysTipsReq
                    _G.LuaNetRequire = M.sysTipsReq
                end
            end)
        end
        if M.imgWork then pcall(M.imgWork, now) end
        return tick0(...)
    end
end

-- 2026-11-06 (user: dcb12345 picked Kakashi and got no guide, then a new level 1 role picked Naruto and got the level 20 arena
-- guide and hung in the lobby). The pre-login 格斗高手 choice saves isDisplaySkipNewPlayerTutorial=1 under the key of "no account
-- yet" ("_1_"), a new role reads the same key at its first lobby, and 格斗新手 never clears it. Reproduced on the release APK.
-- Here, on every ZONE_LOGIN: a role that did not pick 格斗高手 clears the flag before its lobby reads it, a pre-login choice counts
-- as the choice (no second SkipGuideView in the lobby), and a Kakashi role retries the story while the flag is still 1, since
-- main.lua asks once, 1.5s after the skip reply, and a lobby not ready by then would never open it.
do
    local tick0, nextGuard, nextRetry = M.tick, 0, 0
    -- (18/11, user: a new Kakashi role "could not tap anything" on the veteran story (NewbieSkipStoryView): the story goes on
    -- from its full screen MaskBtn, but the dialogue box (NinjaSwitch/Centre/BgGroup, its NameBg) has colliders of its own
    -- that swallow a tap on the words, where every player taps. The speakers' boxes lose their colliders while it shows.)
    local function storyTaps()
        -- (the window manager's own handle: several objects are named "UI Root", GameObject.Find took another)
        local v = CS.KH.KHUIManager.LuaGetInstance():GetTopWindow()
        if v == nil or v.name ~= 'UILua/NewUser/NewbieSkipStoryView' then return end
        -- (each speaker has its own box, Centre / Left..., shown as the story goes: all of them, every half second)
        local g = v.transform:Find('OpenAniContainer/ViewContainer/NinjaSwitch')
        if g == nil then return end
        for _, ty in ipairs({UE.Collider, UE.Collider2D}) do
            local cs = g:GetComponentsInChildren(typeof(ty), true)
            for k = 0, cs.Length - 1 do if cs[k].enabled then cs[k].enabled = false end end
        end
    end
    local nextStory = 0
    local KEY = 'isDisplaySkipNewPlayerTutorial'
    local function field(o, k)
        local ok, v = pcall(function() return o[k] end)
        if ok then return v end
    end
    local function guard(now)
        local s, K = NARUTO_LOCAL_LOGIN, CS.KH
        if s == nil then return end
        local r = s.lastZoneLoginResponse
        if r ~= nil and r ~= s.guideGuardResp then
            s.guideGuardResp = r
            local player = field(r, 'player_info')
            local level = tonumber(tostring(field(player, 'level') or 0)) or 0
            local veteran = s.loginSkipDecision == true or field(player, 'skip_beginner_guide_flag') == true or level >= 20
            -- The key's account part changes during lobby entry (seen: per account at this reply, "_1_" when the lobby reads
            -- it), so the flag is cleared under whichever key is current for the first two minutes, not just once.
            -- guide1206 (NRT đợt 19 r119/r122: a novice role, after 2-10 and joining an organisation, got the veteran story
            -- 101 "…让卡卡西老师带你去决斗场" back in the lobby): the key left at 1 by an earlier 格斗高手 pick on the device was
            -- cleared only for 2 minutes. A novice never uses it: it stays 0 for the whole session (a 格斗高手 pick later,
            -- from the lobby icon, ends this below).
            s.guideNoviceUntil = (not veteran) and math.huge or nil
            -- 2026-11-09: value 2 = "menu hidden, finger on 决斗场" (NewUserOperation.ShowNewbiePVPGuideTouchView); only a tap
            -- on that finger sets it back to 0. Quit while it shows and every later lobby hides its menu with no finger
            -- (kakashi_test19 L32 lost the whole lobby). A login that did not just pick 格斗高手 drops a left-over 2.
            s.guideStaleUntil = (s.loginSkipDecision ~= true) and (now + 120) or nil
            local model = nil
            pcall(function() model = K.KHPluginManager.Instance:GetModel('Boot') end)
            if field(model, 'skip_beginner_guide') == true then
                s.skipGuideOffered = true
                if not veteran then s.guideDecidePending = true end
            end
        end
        local ui = K.KHUIManager.LuaGetInstance()
        if s.guideDecidePending and ui:FindWindowBy('PlayerBarUI') ~= nil then
            s.guideDecidePending = nil
            local p = K.RemoteModel.Instance.Player
            if p:GetOpenInfo(113) == false then p:SetOpenBit(113) end
        end
        if (s.veteranApplied or 0) > (s.guideGuardApplied or 0) then
            s.guideGuardApplied = s.veteranApplied
            s.guideRetryUntil = now + 45
            s.guideNoviceUntil = nil -- 格斗高手 picked later, from the lobby icon
            s.guideStaleUntil = nil -- this session's own story may set 2 now
        end
        if (s.guideStaleUntil or 0) > now and K.KHUtil.GetInt(KEY, 0) == 2 then
            K.KHUtil.SetInt(KEY, 0)
            K.KHUtil.Save()
            pcall(function()
                local page = ui:FindWindowBy((UIDef or CS.KH.UIDef).MAIN_PAGE_VIEW)
                if page ~= nil then page:ShowAllEntries(true) end
            end)
            print('NarutoGuide stale 2 cleared')
        end
        if (s.guideNoviceUntil or 0) > now and K.KHUtil.GetInt(KEY, 0) ~= 0 then
            K.KHUtil.SetInt(KEY, 0)
            K.KHUtil.Save()
        end
        if (s.guideRetryUntil or 0) > now and s.veteranStoryPending == nil and now >= nextRetry then
            nextRetry = now + 1
            if K.KHUtil.GetInt(KEY, 0) ~= 1 then s.guideRetryUntil = nil; return end
            local top = ui:GetTopWindow()
            if top ~= nil and top.name == 'MainUI' then
                K.KHPluginManager.Instance:GetPluginByName('NewUserPlugin'):SendMessageForLua('TryOpenNewPlayerTutorial', nil)
            end
        end
    end
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextGuard then
            nextGuard = now + 0.1
            pcall(guard, now)
            if now >= nextStory then nextStory = now + 0.5; pcall(storyTaps) end
        end
        return tick0(...)
    end
end

-- jump1224 (user 24/12: "nhận giftcode lên cấp luôn sẽ bị lỗi không ấn được gì cả"): a novice role taken past level 20 by an EXP
-- gift before the beginner stages are done hangs on the "Trang bị" guide (its finger waits on a menu laid out for level 6). The
-- feature / guide bits of the veteran start are marked done as soon as the level jumps; the server does the same at login.
do
    local BITS = {4, 5, 7, 12, 14, 17, 18, 19, 20, 23, 24, 25, 28, 32, 36, 39, 44, 52, 53, 54, 55, 56, 60, 62, 63,
        66, 70, 71, 74, 96, 98, 100, 101, 107, 109, 113}
    local tick0, nextAt = M.tick, 0
    local function jumped()
        local s = NARUTO_LOCAL_LOGIN
        if s == nil or s.lastZoneLoginResponse == nil then return end
        local R = CS.KH.RemoteModel.Instance
        local p = R.Player
        if p == nil or (tonumber(tostring(p.Level)) or 0) < 20 then return end
        local info = s.lastZoneLoginResponse.player_info
        if info ~= nil and info.skip_beginner_guide_flag == true or (s.veteranApplied or 0) > 0 then return end
        local has, d = R.DungeonInfo.DungeonClear:TryGetValue(101014)
        if has and d ~= nil and (tonumber(tostring(d.star_level)) or 0) > 0 then return end
        local n = 0
        for _, b in ipairs(BITS) do if p:GetOpenInfo(b) == false then p:SetOpenBit(b); n = n + 1 end end
        if n > 0 then pcall(UE.Debug.Log, 'NarutoGuide jump1224 ' .. n .. ' bits') end
    end
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextAt then
            nextAt = now + 1
            local ok, e = pcall(jumped)
            if not ok and not M.jumpErr then M.jumpErr = true; pcall(UE.Debug.Log, 'NarutoGuide jump1224 err ' .. tostring(e)) end
        end
        return tick0(...)
    end
end

-- 2026-11-06 (players: English game full of Chinese images): local-lang.lua's image sync wrote the manifest only at the
-- very end. A quit, a language change or one failed file lost all progress (the next start compared with the old manifest
-- and fetched everything again), and every file already replaced no longer matched the old manifest, so the loader fell
-- back to the game's Chinese bundle until a full run finished. Here the manifest always lists what is really on disk: old
-- translated files stay in use until replaced, new files are added as they arrive, a restart resumes (files already
-- replaced by an earlier run are recognised by their hash), a failed file is retried and never stops the others.
do
    local IO, root = CS.System.IO, UE.Application.persistentDataPath
    local CHECK_SLICE, SAVE_FILES, SAVE_SECONDS = 0.008, 25, 5
    local RETRY = {2, 5, 15}
    local ROUNDS, ROUND_WAIT = 3, 30
    local J = CS.MiniJSON.Json
    local function field(d, key) if d ~= nil and d:ContainsKey(key) then return d:get_Item(key) end end
    -- (imgreload1124) extra.lua is loaded again when the text pack updates (first start after a deploy): the timer
    -- queue and the hash pass live on M, so a sync in progress keeps going in the new copy (before, its next step went
    -- into the old queue nobody ticked, M.isyncing stayed true and no image was fetched until the game was restarted).
    local fresh = M.imgState == nil
    local S = M.imgState or {timers = {}}
    M.imgState = S
    local timers = S.timers
    local function later(sec, fn) timers[#timers + 1] = {UE.Time.unscaledTime + sec, fn} end
    M.imgWork = function(now)
        for i = #timers, 1, -1 do
            if now >= timers[i][1] then
                local fn = table.remove(timers, i)[2]
                local ok, e = pcall(fn)
                if not ok then warn('imgsync', e); M.isyncing = false end
            end
        end
        if S.checks then
            local ok, e = pcall(S.checks, UE.Time.realtimeSinceStartup)
            if not ok then warn('imgsync', e); S.checks = nil; M.isyncing = false end
        end
    end
    local function get(url, done)
        local r = UE.Networking.UnityWebRequest.Get(url)
        r.timeout = 120
        r:SetRequestHeader('X-Naruto-Lang', M.code)
        M.inflight = M.inflight or {}
        M.inflight[r] = true
        r:SendWebRequest():completed('+', function(_)
            local ok, e = pcall(done, r.responseCode, r)
            if not ok then warn('imgsync', e); M.isyncing = false end
            M.inflight[r] = nil
            pcall(function() r:Dispose() end)
        end)
    end
    M.restart0 = M.restart0 or M.restart
    function M.restart() M.restarted = true; return M.restart0() end
    -- iosreboot1212 (người dùng 12/12: "tôi không muốn nó qua link đó"): trên iPhone KHGlobalExt.RebootGame mở Safari
    -- (hyrz.qq.com) để gọi lại app. iOS không tự mở lại được -> hộp báo rồi đóng game, người chơi bấm icon mở lại.
    if UE.Application.platform == UE.RuntimePlatform.IPhonePlayer and not M.iosReboot then
        M.iosReboot = true
        M.restart0 = function()
            local T = {vi = 'Đã tải xong. Game sẽ đóng lại, vui lòng mở lại game để áp dụng.',
                en = 'Download complete. The game will close, please open it again to apply.',
                zh = '下载完成。游戏将关闭，请重新打开游戏以生效。',
                th = 'ดาวน์โหลดเสร็จแล้ว เกมจะปิดลง กรุณาเปิดเกมอีกครั้งเพื่อใช้งาน',
                id = 'Unduhan selesai. Game akan ditutup, silakan buka kembali untuk menerapkan.',
                ms = 'Muat turun selesai. Permainan akan ditutup, sila buka semula untuk menggunakannya.',
                pt = 'Download concluído. O jogo será fechado, abra-o novamente para aplicar.',
                ja = 'ダウンロードが完了しました。ゲームを終了します。もう一度起動して適用してください。',
                ko = '다운로드가 완료되었습니다. 게임이 종료됩니다. 다시 실행하여 적용하세요.'}
            local function quit() pcall(function() UE.Application.Quit() end) end
            -- resgate1218: KHUtilForLua.ShowMsgOK takes only the text (no callback: OK never closed the game), so the
            -- two-button box, both buttons close
            if not pcall(function() CS.KH.KHUtilForLua.ShowMsgOKCancel(T[M.tc] or T.en, nil, quit, nil, quit) end) then quit() end
        end
    end
    -- ios1209: iPhone tải gói ảnh iOS (bundle dựng cho iOS, id khác Android) ở /local-game/images-ios. shinobi-ios.lua của IPA
    -- chỉ nhận hàm syncImages được định nghĩa khi NARUTO_IMG_IOS = true (bản cũ/bản trong main.lua tải gói Android -> bị chặn).
    local imgPath = UE.Application.platform == UE.RuntimePlatform.IPhonePlayer and '/local-game/images-ios/' or '/local-game/images/'
    NARUTO_IMG_IOS = true
    function M.syncImages(code, after)
        code = code or M.code
        if code == 'zh' or NARUTO_SERVER_URL == nil then if after then after(false) end; return end
        -- (imglang1117) đổi ngôn ngữ khi gói ảnh ngôn ngữ cũ còn đang tải: trước đây lệnh mới bị bỏ qua và game khởi
        -- động lại với ảnh cũ (người chơi chọn English vẫn thấy ảnh tiếng Việt). Giờ lượt mới thay lượt cũ (M.igen).
        if M.isyncing and M.isyncCode == code then if after then after(false) end; return end
        M.igen = (M.igen or 0) + 1
        local gen = M.igen
        local function stale() return gen ~= M.igen end
        M.isyncing = true; M.isyncCode = code; M.imgAfter = after; M.imageStatus = 'manifest'
        local base, dir = 'https://jbdd0000-lgtm.github.io' .. imgPath .. code .. '/', root .. '/naruto-bundles' -- tw: image pack from our server
        local mpath, firstMark = dir .. '/manifest.json', root .. '/naruto-bundles-first.txt'
        local langMark = root .. '/naruto-bundles-lang.txt'
        local packLang = IO.File.Exists(langMark) and match(IO.File.ReadAllText(langMark), '%l+') or nil
        -- gói trên máy là ngôn ngữ khác (lượt đổi trước bị ngắt): tải xong thì khởi động lại một lần như lần đầu
        if not IO.File.Exists(mpath) or (packLang and packLang ~= code) then pcall(IO.File.WriteAllText, firstMark, '1') end
        -- par1212: máy chưa có gói ảnh -> dấu "none" để màn chặn (imgblock1203) hiện tiến độ ngay lượt tải đầu
        if not IO.File.Exists(mpath) and packLang == nil then pcall(IO.File.WriteAllText, langMark, 'none') end
        -- (imgstale1211, user 11/12: nút 冒险 mới đã lên mà máy vẫn ảnh cũ) bundles fetched by this run; a bundle the game
        -- already loaded this session (NARUTO_BUNDLES.checked has it) keeps its old images in memory until the next start.
        local got = {}
        local function finish(s)
            if stale() then return end
            M.imageStatus = s; M.isyncing = false
            UE.Debug.Log('NarutoImages ' .. s)
            local done = s == 'ok' or find(s, '^ok ') ~= nil
            local loaded = {}
            if done and type(NARUTO_BUNDLES) == 'table' and type(NARUTO_BUNDLES.checked) == 'table' then
                for name in pairs(got) do
                    if NARUTO_BUNDLES.checked[name] ~= nil then loaded[#loaded + 1] = name end
                end
            end
            -- (imgreload1210) the main.lua hook read manifest.json once at start; files updated by this sync then failed its
            -- size/sha256 check and the game showed the Chinese originals until the next start. Reload its list now.
            if done and type(NARUTO_BUNDLES) == 'table' and NARUTO_BUNDLES.list and IO.File.Exists(mpath) then pcall(function()
                local files = CS.MiniJSON.Json.Deserialize(IO.File.ReadAllText(mpath)):get_Item('files')
                local list, n = {}, 0
                for i = 0, files.Count - 1 do
                    local f = files[i]
                    list[tostring(f:get_Item('name'))] = {tonumber(f:get_Item('size')), tostring(f:get_Item('sha256'))}
                    n = n + 1
                end
                NARUTO_BUNDLES.list, NARUTO_BUNDLES.checked, NARUTO_BUNDLES.count = list, {}, n
                UE.Debug.Log('NarutoImages reloaded list ' .. n)
            end) end
            if after then after(done) end
            if done and IO.File.Exists(firstMark) then
                pcall(IO.File.Delete, firstMark)
                if not M.restarted and s ~= 'ok 0' then return M.restart() end
            end
            if #loaded > 0 and not M.restarted and not M.askedReload then
                M.askedReload = true
                UE.Debug.Log('NarutoImages stale loaded ' .. table.concat(loaded, ' '))
                local T = {vi = 'Đã tải hình ảnh mới. Khởi động lại game để hiển thị?',
                    en = 'New images downloaded. Restart the game to show them?',
                    zh = '新图片已下载。是否重启游戏以显示？',
                    th = 'ดาวน์โหลดรูปภาพใหม่แล้ว เริ่มเกมใหม่เพื่อแสดงหรือไม่?',
                    id = 'Gambar baru telah diunduh. Mulai ulang game untuk menampilkannya?',
                    ms = 'Imej baharu telah dimuat turun. Mulakan semula permainan untuk memaparkannya?',
                    pt = 'Novas imagens baixadas. Reiniciar o jogo para exibi-las?',
                    ja = '新しい画像をダウンロードしました。ゲームを再起動して表示しますか？',
                    ko = '새 이미지를 다운로드했습니다. 게임을 다시 시작하여 표시할까요?'}
                pcall(function()
                    CS.KH.KHUtilForLua.ShowMsgOKCancel(T[M.tcOf(code)] or T.en, nil, function() M.restart() end, nil, function() end)
                end)
            end
        end
        local function atomic(text)
            IO.File.WriteAllText(mpath .. '.tmp', text)
            if IO.File.Exists(mpath) then IO.File.Delete(mpath) end
            IO.File.Move(mpath .. '.tmp', mpath)
        end
        local function fetchManifest(try)
            get(base .. 'manifest.json', function(status, r)
                if stale() then return end
                if status ~= 200 then
                    if try > #RETRY then return finish('manifest http ' .. tostring(status)) end
                    return later(RETRY[try], function() fetchManifest(try + 1) end)
                end
                local text = r.downloadHandler.text
                local doc = J.Deserialize(text)
                local files = field(doc, 'files')
                -- img1213 (người dùng 13/12: "tải gói ngôn ngữ cũng R2 như tải patch"): manifest (vẫn từ server, no-cache) có
                -- "cdn" = https://cdn.shinobi.asia/img/ -> bundle tải ở <cdn><sha256>.bin (tên theo nội dung, Cloudflare cache).
                -- Lỗi/404/sai size hay sha256 thì file đó tải lại từ server như cũ; 12 lần CDN hỏng liền nhau thì cả lượt về server.
                local cdn = field(doc, 'cdn')
                cdn = type(cdn) == 'string' and match(cdn, '^https?://[%w%.%-]+/[%w/_%-]*/$') and cdn or nil
                -- img1213c (nhật ký Cloudflare 13/12: máy cài mới ở TH/VN tải bản vá http://cdn.shinobi.asia bình thường nhưng
                -- không request https /img/ nào tới được Cloudflare): https hỏng 6 lần liền -> http cùng địa chỉ (nội dung vẫn
                -- kiểm size + sha256 theo manifest lấy qua https), rồi mới về server.
                local cdnHttp = cdn and string.sub(cdn, 1, 8) == 'https://' and ('http://' .. string.sub(cdn, 9)) or nil
                local cdnBad, nCdn, nSrv = 0, 0, 0
                if cdn then UE.Debug.Log('NarutoImages cdn ' .. cdn) end
                IO.Directory.CreateDirectory(dir)
                local old, cur, keep, list = {}, {}, {['manifest.json'] = true}, {}
                local oldText = IO.File.Exists(mpath) and IO.File.ReadAllText(mpath)
                if oldText then
                    local l = field(J.Deserialize(oldText), 'files')
                    for i = 0, (l and l.Count or 0) - 1 do
                        old[tostring(field(l[i], 'name'))] = {sha = tostring(field(l[i], 'sha256'))}
                    end
                end
                for i = 0, files.Count - 1 do
                    local f = {name = tostring(field(files[i], 'name')), sha = tostring(field(files[i], 'sha256')),
                        size = tonumber(field(files[i], 'size')) or -1}
                    if not match(f.name, '^%d+%.assetbundle$') or f.size > 64 * 1048576 then return finish('bad file ' .. f.name) end
                    keep[f.name] = true
                    list[#list + 1] = f
                end
                local function save()
                    local o = {}
                    for name, e in pairs(cur) do
                        o[#o + 1] = format('{"name":"%s","sha256":"%s","size":%d}', name, e.sha, e.size)
                    end
                    atomic('{"partial":true,"files":[' .. table.concat(o, ',') .. ']}')
                end
                -- par1212 (người dùng 12/12, iPhone cài mới: gói ảnh ~4400 file tải từng file một, ~1 file/giây): 6 file cùng lúc.
                local WORKERS = cdn and 8 or 6
                local function run(queue)
                    local done, failed, unsaved, savedAt, round = 0, {}, 0, UE.Time.unscaledTime, 1
                    local total = #queue
                    local pos, active, ended = 0, 0, false
                    local function complete()
                        local names = IO.Directory.GetFiles(dir)
                        for k = 0, names.Length - 1 do
                            if not keep[IO.Path.GetFileName(names[k])] then pcall(IO.File.Delete, names[k]) end
                        end
                        atomic(text)
                        pcall(IO.File.WriteAllText, langMark, code)
                        if cdn then UE.Debug.Log('NarutoImages from cdn ' .. nCdn .. ' server ' .. nSrv) end
                        finish('ok ' .. done)
                    end
                    local pump
                    local function roundEnd()
                        save()
                        if #failed == 0 then return complete() end
                        if round >= ROUNDS then return finish(#failed .. ' files failed') end
                        round = round + 1
                        queue, failed, pos, ended = failed, {}, 0, false
                        M.imageStatus = 'retry round ' .. round
                        return later(ROUND_WAIT, function() pump() end)
                    end
                    local function fetch(f, try)
                        local viaCdn = cdn ~= nil and not f.noCdn
                        -- img1213e: nginx trả 302 mọi bundle sang R2; lượt tải từ server của extra (R2 hỏng/tắt) luôn gắn ?src=origin để nginx không đẩy lại
                        get(viaCdn and (cdn .. f.sha .. '.bin') or (base .. f.name .. '?src=origin'), function(st, r2)
                            if stale() then return end
                            local data = st == 200 and r2.downloadHandler.data or nil
                            if data == nil or #data ~= f.size or M.sha256(data) ~= f.sha then
                                warn('imgsync', f.name .. (viaCdn and ' cdn' or '') .. ' http ' .. tostring(st))
                                if viaCdn then
                                    -- img1213: CDN thiếu/hỏng file này -> lấy ngay từ server (không tính là một lần thử)
                                    f.noCdn = true
                                    cdnBad = cdnBad + 1
                                    if cdnBad >= 6 and cdn and cdnHttp and cdn ~= cdnHttp then
                                        cdn, cdnBad = cdnHttp, 0
                                        UE.Debug.Log('NarutoImages cdn http ' .. cdn)
                                    elseif cdnBad >= 12 and cdn then UE.Debug.Log('NarutoImages cdn off'); cdn = nil end
                                    return later(0, function() fetch(f, try) end)
                                end
                                if try > #RETRY then failed[#failed + 1] = f; active = active - 1; return later(0, function() pump() end) end
                                return later(RETRY[try], function() fetch(f, try + 1) end)
                            end
                            if viaCdn then nCdn = nCdn + 1; cdnBad = 0 else nSrv = nSrv + 1 end
                            local path = dir .. '/' .. f.name
                            IO.File.WriteAllBytes(path .. '.tmp', data)
                            cur[f.name] = nil -- (its old copy is about to go)
                            if IO.File.Exists(path) then IO.File.Delete(path) end
                            IO.File.Move(path .. '.tmp', path)
                            cur[f.name] = {sha = f.sha, size = f.size}
                            got[f.name] = true
                            done = done + 1; unsaved = unsaved + 1; active = active - 1
                            M.imageStatus = done .. '/' .. total
                            if M.progress then pcall(M.progress, 'images', done, total) end
                            local now = UE.Time.unscaledTime
                            if unsaved >= SAVE_FILES or now - savedAt >= SAVE_SECONDS then
                                save(); unsaved = 0; savedAt = now
                            end
                            -- on the next tick: a long chain of completed callbacks must not nest
                            later(0, function() pump() end)
                        end)
                    end
                    pump = function()
                        if stale() then return end
                        while active < WORKERS and pos < #queue do
                            pos = pos + 1; active = active + 1
                            M.imageStatus = done .. '/' .. total
                            fetch(queue[pos], 1)
                        end
                        -- img1213: several pumps queued in the same frame all saw the round over (finish ran 2-4 times)
                        if active == 0 and pos >= #queue and not ended then ended = true; return roundEnd() end
                    end
                    pump()
                end
                -- What is really on disk: the old manifest says so for files it has with the new hash; any other file may be
                -- new (replaced by an interrupted run) or still old, so it is hashed, a few per frame.
                local queue, unknown = {}, {}
                for _, f in ipairs(list) do
                    local path, o = dir .. '/' .. f.name, old[f.name]
                    local there = IO.File.Exists(path)
                    if o and o.sha == f.sha and there and IO.FileInfo(path).Length == f.size then
                        cur[f.name] = {sha = f.sha, size = f.size}
                    elseif there then
                        unknown[#unknown + 1] = f
                    else
                        queue[#queue + 1] = f
                    end
                end
                local n, kept = 1, 0
                M.imageStatus = 'check ' .. #unknown
                local function checked()
                    if stale() then return end
                    -- máy chưa có dấu ngôn ngữ (bản trước 17/11) mà phải tải lại nhiều: gói đang dùng lệch, khởi động lại sau khi xong
                    if not packLang and #queue >= 200 then
                        pcall(IO.File.WriteAllText, firstMark, '1')
                        -- pick1226b: the APK's first-launch picker now leaves an (almost) empty pack: show the progress screen
                        if not IO.File.Exists(langMark) then pcall(IO.File.WriteAllText, langMark, 'none') end
                    end
                    UE.Debug.Log('NarutoImages have ' .. (#list - #queue) .. ' get ' .. #queue .. ' old kept ' .. kept)
                    save()
                    run(queue)
                end
                if #unknown == 0 then return checked() end
                S.checks = function(t0)
                    if stale() then S.checks = nil; return end
                    while n <= #unknown do
                        local f = unknown[n]
                        n = n + 1
                        local path, o = dir .. '/' .. f.name, old[f.name]
                        local h = M.sha256(IO.File.ReadAllBytes(path))
                        if h == f.sha then
                            cur[f.name] = {sha = f.sha, size = f.size}
                        else
                            queue[#queue + 1] = f
                            if o and h == o.sha then
                                cur[f.name] = {sha = o.sha, size = IO.FileInfo(path).Length}
                                kept = kept + 1
                            end
                        end
                        if UE.Time.realtimeSinceStartup - t0 >= CHECK_SLICE then return end
                    end
                    S.checks = nil
                    checked()
                end
            end)
        end
        fetchManifest(1)
    end
    NARUTO_IMG_IOS = nil
    -- iosimg1212 (người dùng 12/12, cài mới trên iPhone: "không thấy bước tải ảnh ngôn ngữ"): lần gọi syncImages lúc khởi
    -- động (local-lang.lua) chạy trước khi shinobi-ios.lua nhận hàm iOS này nên rơi vào hàm rỗng, và màn chặn tải ảnh chỉ
    -- chạy khi đã có naruto-bundles-lang.txt -> máy mới không bao giờ tải gói ảnh. Chưa có gói thì bắt đầu ở đây, ghi
    -- naruto-bundles-lang.txt = "none" để màn chặn hiện tiến độ; tải xong ghi mã ngôn ngữ và khởi động lại một lần.
    if UE.Application.platform == UE.RuntimePlatform.IPhonePlayer and not M.iosFirstSync and not M.isyncing
            and M.code ~= nil and M.code ~= 'zh' and NARUTO_SERVER_URL ~= nil
            and not IO.File.Exists(root .. '/naruto-bundles/manifest.json') then
        M.iosFirstSync = true
        if not IO.File.Exists(root .. '/naruto-bundles-lang.txt') then pcall(IO.File.WriteAllText, root .. '/naruto-bundles-lang.txt', 'none') end
        UE.Debug.Log('NarutoImages ios first sync ' .. tostring(M.code))
        pcall(M.syncImages, M.code)
    end
    -- a sync started by a copy of this file without M.imgState (before imgreload1124) cannot be continued here: its steps
    -- wait in that copy's own queue. Start it again (the old run goes stale; files already fetched pass the hash check).
    -- img1213d (Cloudflare 13/12: không máy người chơi nào gọi R2): extra.lua cũ trên máy đã bắt đầu tải ảnh lúc khởi động,
    -- extra.lua mới (có R2) về giữa chừng thì lượt cũ vẫn chạy tới hết từ server. Lượt do bản khác (M.imgImpl) bắt đầu
    -- cũng làm lại bằng hàm này; lượt cũ thành stale, file đã tải qua kiểm hash.
    local IMG_IMPL = 'cdn1213e'
    local otherImpl = M.imgImpl ~= IMG_IMPL
    M.imgImpl = IMG_IMPL
    if (fresh or otherImpl) and M.isyncing and M.isyncCode then
        local code, after = M.isyncCode, M.imgAfter
        M.igen = (M.igen or 0) + 1
        M.isyncing = false
        UE.Debug.Log('NarutoImages resume ' .. tostring(code))
        pcall(M.syncImages, code, after)
    end
    -- img1213 (nhật ký shinobi 13/12: máy cài mới vẫn tải ~4400 bundle từ server): lần mở đầu tiên chưa có gói chữ nên
    -- local-lang.lua trong APK tự tải gói ảnh (từng file một, chỉ từ server, không đặt M.isyncCode) trước khi file này
    -- được nạp. Huỷ request ảnh đang chạy của nó (callback nhận lỗi -> chuỗi dừng, after(false) không làm gì), chờ 1 giây
    -- cho callback đó chạy xong rồi tải bằng hàm ở trên (R2, 8 luồng; file đã tải qua kiểm hash; xong thì tự khởi động
    -- lại một lần như lần cài đầu nhờ naruto-bundles-first.txt).
    if fresh and M.isyncing and M.isyncCode == nil and M.code ~= nil and M.code ~= 'zh' and NARUTO_SERVER_URL ~= nil then
        local n = 0
        for r in pairs(M.inflight or {}) do
            pcall(function()
                if find(tostring(r.url), '/local-game/images', 1, true) then r:Abort(); n = n + 1 end
            end)
        end
        UE.Debug.Log('NarutoImages take over builtin sync, aborted ' .. n)
        if n > 0 then
            later(1, function()
                M.isyncing = false
                M.syncImages(M.code)
            end)
        end
    end
end

-- imgblock1203 (user 03/12: "đổi ngôn ngữ lần nào cũng dính ảnh cũ, thoát ra vào lại nhiều lần mới chuẩn"): the image pack
-- of a newly chosen language was fetched in the background while the game stayed playable, old and new images mixed, and a
-- quit before the end started over at the next launch. While the pack on the device is another language than the one being
-- fetched (naruto-bundles-lang.txt), a full-screen overlay (taps swallowed) shows the progress until the sync ends; the sync
-- then restarts the game (M.syncImages finish). A failed sync is retried every 20 s under the overlay.
do
    local IO, root = CS.System.IO, UE.Application.persistentDataPath
    local T = {
        vi = {'Đang tải hình ảnh ngôn ngữ mới... %d%%', 'Vui lòng không thoát game, game sẽ tự khởi động lại khi xong.', 'Tải chưa xong, đang thử lại...'},
        en = {'Downloading language images... %d%%', 'Please keep the game open, it will restart when done.', 'Download interrupted, retrying...'},
        zh = {'正在下载语言图片... %d%%', '请勿退出游戏，下载完成后游戏将自动重启。', '下载中断，正在重试...'},
        th = {'กำลังดาวน์โหลดรูปภาพภาษา... %d%%', 'กรุณาอย่าปิดเกม เกมจะเริ่มใหม่เองเมื่อเสร็จ', 'ดาวน์โหลดไม่สำเร็จ กำลังลองใหม่...'},
        id = {'Mengunduh gambar bahasa... %d%%', 'Jangan tutup game, game akan dimulai ulang setelah selesai.', 'Unduhan terputus, mencoba lagi...'},
        ms = {'Memuat turun imej bahasa... %d%%', 'Jangan tutup permainan, ia akan dimulakan semula apabila siap.', 'Muat turun terganggu, mencuba semula...'},
        pt = {'Baixando imagens do idioma... %d%%', 'Não feche o jogo, ele reiniciará ao terminar.', 'Download interrompido, tentando novamente...'},
        ja = {'言語の画像をダウンロード中... %d%%', 'ゲームを閉じないでください。完了後に自動で再起動します。', 'ダウンロードが中断されました。再試行中...'},
        ko = {'언어 이미지 다운로드 중... %d%%', '게임을 종료하지 마세요. 완료되면 자동으로 다시 시작됩니다.', '다운로드가 중단되었습니다. 다시 시도 중...'},
    }
    -- (pct1206: the box lives in M: a copy of this file loaded again in the same run built a second box over the first,
    -- and the first copy's frozen one (0%) stayed on top of the live one for the whole download.)
    local nextCheck, retryAt, warned = 0, nil, false
    local function packLang()
        local p = root .. '/naruto-bundles-lang.txt'
        if not IO.File.Exists(p) then return nil end
        return match(IO.File.ReadAllText(p), '%l+')
    end
    local function hide()
        if M.imgBox ~= nil then pcall(function() UE.Object.Destroy(M.imgBox) end) end
        M.imgBox, M.imgLabel = nil, nil
    end
    local function build()
        local ui = UE.GameObject.Find('UI Root')
        if ui == nil then return end
        for _ = 1, 4 do local old = UE.GameObject.Find('NarutoImgBlock'); if old == nil then break end; old.name = 'NarutoImgBlockOld'; pcall(function() UE.Object.Destroy(old) end) end
        local g = UE.GameObject('NarutoImgBlock')
        g.layer = ui.layer
        g.transform:SetParent(ui.transform, false)
        local panel = g:AddComponent(typeof(CS.UIPanel))
        panel.depth = 30000
        pcall(function() panel.sortingOrder = 30000 end)
        local bg = UE.GameObject('Bg')
        bg.layer = ui.layer
        bg.transform:SetParent(g.transform, false)
        local tex = bg:AddComponent(typeof(CS.UITexture))
        tex.mainTexture = UE.Texture2D.whiteTexture
        tex.color = UE.Color(0, 0, 0, 0.85)
        tex.width, tex.height, tex.depth = 4000, 4000, 1
        local col = bg:AddComponent(typeof(UE.BoxCollider))
        col.size = UE.Vector3(4000, 4000, 1)
        local lg = UE.GameObject('NarutoText')
        lg.layer = ui.layer
        lg.transform:SetParent(g.transform, false)
        local lb = lg:AddComponent(typeof(CS.UILabel))
        pcall(function()
            local any = UE.Object.FindObjectsOfType(typeof(CS.UILabel))
            for k = 0, any.Length - 1 do
                local o = any[k]
                if o ~= lb and (o.bitmapFont ~= nil or o.trueTypeFont ~= nil) then
                    lb.bitmapFont = o.bitmapFont; lb.trueTypeFont = o.trueTypeFont
                    break
                end
            end
        end)
        lb.fontSize = 30
        lb.overflowMethod = CS.UILabel.Overflow.ResizeHeight
        lb.width = 1000
        lb.alignment = CS.NGUIText.Alignment.Center
        lb.color = UE.Color(1, 0.85, 0.45, 1)
        lb.depth = 2
        M.imgBox, M.imgLabel = g, lb
    end
    local tick0 = M.tick
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextCheck then
            nextCheck = now + 0.25
            local ok, e = pcall(function()
                local want = M.isyncCode or M.code
                local have = packLang()
                local pending = want ~= nil and want ~= 'zh' and NARUTO_SERVER_URL ~= nil and have ~= nil and have ~= want
                if not pending then retryAt = nil; return hide() end
                local t = T[M.tcOf(want)] or T.en
                local line
                if M.isyncing then
                    retryAt = nil
                    local d, n = match(tostring(M.imageStatus or ''), '^(%d+)/(%d+)$')
                    local pct = (d and tonumber(n) > 0) and math.floor(tonumber(d) * 100 / tonumber(n)) or 0
                    line = format(t[1], pct) .. '\n' .. t[2]
                else
                    -- the sync ended without the pack (network): try again
                    line = t[3] .. '\n' .. t[2]
                    if retryAt == nil then retryAt = now + 20 end
                    if now >= retryAt then retryAt = nil; pcall(M.syncImages, want) end
                end
                if M.imgBox == nil or not pcall(function() return M.imgBox.activeSelf end) then M.imgBox = nil; build() end
                local label = M.imgLabel
                -- (pct1206: written past the text setter, which the release APK's bootstrap (18/11) hooks for every label)
                if label ~= nil and (M.imgLine ~= line or label.mText ~= line) then
                    M.imgLine = line
                    pcall(function() label.mText = line; label:MarkAsChanged() end)
                    if now >= (M.pctLogAt or 0) then M.pctLogAt = now + 15; pcall(UE.Debug.Log, 'NarutoImgBlock ' .. tostring(M.imageStatus) .. ' | ' .. tostring(label.text)) end
                end
            end)
            if not ok and not warned then warned = true; pcall(UE.Debug.Log, 'NarutoImgBlock ' .. tostring(e)) end
        end
        return tick0(...)
    end
end
-- 2026-11-10 (fix46, backend/tools/qa/hs-28.png): 商城 → 限定装扮 (LimitDecorationShop, il2cpp) main view. The game puts
-- the 人气 icon and the type tag (战场 / 决斗 … images) right after the goods name ("主场景：十尾战场"), so a long
-- translated name pushed the tag over the 查看详情 link ("BATTLE" on "Xem chi tiết"). A "类型：名字" label of that view
-- (a full-width colon, no digit, one line) keeps at most 1.1x the Chinese width: its short wording when that fits, else it
-- shrinks in that box (the label's own overflow comes back with the next text, adjust() M.ov0).
do
local LDS_CAP = 1.1
local lower = string.lower
local function inLDS(t)
    for _ = 1, 12 do
        if t == nil then return false end
        if find(lower(t.name), 'limitdecorationshop', 1, true) then return true end
        t = t.parent
    end
    return false
end
local adjL = M.adj
function M.adj(label, zh, tr)
    local out = adjL(label, zh, tr)
    if type(out) ~= 'string' or type(zh) ~= 'string' or not find(zh, '：', 1, true) or find(zh, '%d') or find(zh, '\n', 1, true) then
        return out
    end
    local ok, r = pcall(function()
        if not inLDS(label.transform) then return nil end
        local fs, em = label.fontSize, ctx.ems
        local cap = math.floor(em(zh, 'game') * fs * LDS_CAP)
        if em(out) * fs <= cap then return nil end
        local s = shortOf(zh)
        if s ~= nil and s ~= out and em(s) * fs <= cap then return s end
        label.overflowMethod = CS.UILabel.Overflow.ShrinkContent
        label.width = cap
        return nil
    end)
    if not ok then warn('lds name', r) elseif r then return r end
    return out
end
end
-- 2026-11-14 (zombie1114): the 绝迹战场 pick-room names (UIZombieNinjaSelect_SelectedItem.LabelName) get the robot
-- name ("Ninja Mây 474") before NGUI's OnInit, while mText still holds the prefab placeholder 一二三四五六: onInit
-- translated that placeholder over the name, M.rev / M.src kept it and the 0.3 s re-layout scrolled it ("Một hai ba bốn
-- năm sáu" on 2-4 robot seats). A label whose shown text is the Latin text the game last set (not this Chinese's
-- translation or short wording) keeps it; on the re-layout / relay() the stale Chinese is dropped.
local adjZ = M.adj
M.zkeep = M.zkeep or {}
if getmetatable(M.rev) == nil then
    setmetatable(M.rev, {__newindex = function(t, k, v)
        if M.zkeep[k] ~= nil and M.zkeep[k] == v then M.zkeep[k] = nil; return end
        rawset(t, k, v)
    end})
end
function M.adj(label, zh, tr)
    local ok, id = pcall(K, label)
    local last = ok and M.last[id]
    if type(last) == 'string' and last ~= '' and last ~= tr and not find(last, '[\228-\233]') and label.text == last
        and shortOf(zh) ~= last and not (M.cellOut and M.cellOut[id] == last) then -- (tt1124: a cell name cellLay shortened)
        -- init (onInit reads mText, still the prefab's Chinese, while the game's text is already set): keep the name
        local okM, mt = pcall(function() return label.mText end)
        if okM and mt == zh then
            M.zkeep[last] = zh -- (onInit then writes M.rev[last] = zh: skipped below, or every label set to this
            return last        -- name later, the battle HUD's own name, would be "translated" into the placeholder)
        end
        -- relay() of a wrong M.rev entry, or the re-layout of the stale Chinese: nothing changes
        if M.rev[last] == zh or M.relaid[id] == zh and debug.getinfo(2, 'S').what == 'Lua' then
            if M.rev[last] == zh then M.rev[last] = nil end
            M.src[id], M.redo[id], M.relaid[id], M.pend[id] = nil, nil, nil, nil
            return nil
        end
    end
    return adjZ(label, zh, tr)
end
-- 2026-11-15 (user: "ẩn đi"): Settings' Tencent support phone (TelNum 客服电话：0755-…) and its ICP licence link
-- (粤B2-20090059-1748A) are hidden in every translated language: the label is switched off, so it is not tappable.
local adjT = M.adj
local TENCENT_HIDE = {'^客服电话', '粤B2%-%d'}
function M.adj(label, zh, tr)
    if type(zh) == 'string' then
        for _, pat in ipairs(TENCENT_HIDE) do
            if find(zh, pat) then
                pcall(function() label.gameObject:SetActive(false) end)
                return ''
            end
        end
    end
    return adjT(label, zh, tr)
end
-- 2026-11-20 (user: "dư khung quá"): a one-line ResizeHeight tip (lobby bubble "挑战获得大量经验，铜币和声望") whose
-- translation needs more width was made ShrinkContent two lines tall by adjust(): the text shrank into one line and
-- the bubble, sized from the label, stood a line too tall. The bubble's label wraps again, as in the original.
local adjH = M.adj
function M.adj(label, zh, tr)
    local out = adjH(label, zh, tr)
    local ok, err = pcall(function()
        if type(zh) ~= 'string' or find(zh, '\n', 1, true) or label.gameObject.name ~= 'Content' then return end
        local p = label.transform.parent; local g = p and p.parent; local b = g and g.parent
        if not (p and p.name == 'bg' and g.name == 'group' and b and find(b.name, '^BubbleTip')) then return end
        -- the bubble is sized from its label: like the original (挑战获得大量经验，铜币和声望 wraps to two lines there) the
        -- text wraps at the game's size and the box grows with it, instead of shrinking into one line of a two-line box
        if label.overflowMethod == OV.ShrinkContent then
            label.overflowMethod = OV.ResizeHeight
            label.maxLineCount = 0
            UE.Debug.Log('NarutoLang tipwrap ' .. label.width .. ' ' .. zh)
        end
        -- tipw1128 (user 28/11: "chỗ này đang to hơn chữ khá nhiều"): the box keeps the width the Chinese needed for
        -- two lines, so a translation that fits on one shorter line sat in a box far wider than its text. A one-line
        -- text now narrows the label (the box follows it) to the text + a small margin; the label's own width is kept
        -- per object, so the next tip shown in the same bubble starts from the game's width again.
        if label.overflowMethod ~= OV.ResizeHeight then return end
        M.tipBase = M.tipBase or setmetatable({}, {__mode = 'k'})
        local base = M.tipBase[label] or label.width
        M.tipBase[label] = base
        local text = type(out) == 'string' and out or (type(tr) == 'string' and tr or label.text)
        local n = math.ceil(need(label, text)) + 12
        local W = n < base and math.max(n, 120) or base
        if label.width ~= W then label.width = W end
    end)
    if not ok then UE.Debug.Log('NarutoLang tiperr ' .. tostring(err)) end
    return out
end

-- dot4 (15/11, sheet NRT đợt 4): texts the client joins at runtime with no entry for the whole text. local-lang.lua
-- translate() calls M.fb(s) before its fragments; M.ex / M.nt are the pack's exact strings and number templates.
-- 1) colour + name pairs: "[ffffff]赤铜矿石[-]已足够" is the template "{0}{1}[-]已足够" (the numeric rule of adjacent
--    placeholders never let it match): each "[code]<Chinese name>[-]" becomes {n}{n+1}[-], numbers {n} in order.
-- 2) Chinese ordinals: "第四十二次" -> "第42次", looked up again.
-- 3) whole entries joined ("第七十七届巅峰对决", "恭喜解锁 仙能雕纹", "七星剑70级", "影之忍刀+2"): the fewest exact
--    entries / number templates (2+ CJK characters, or 1 with a digit, longest first); what is left must not be CJK
--    (，：（） become Latin). Pieces are joined with a space (none in ja / th).
do
    local CJK, byte, char = '[\228-\233]', string.byte, string.char
    local CN = {['零'] = 0, ['一'] = 1, ['二'] = 2, ['两'] = 2, ['三'] = 3, ['四'] = 4, ['五'] = 5, ['六'] = 6, ['七'] = 7, ['八'] = 8, ['九'] = 9}
    local function cnum(s)
        local total, cur = 0, 0
        for c in s:gmatch(CHAR) do
            if CN[c] then cur = CN[c]
            elseif c == '十' then total = total + (cur == 0 and 1 or cur) * 10; cur = 0
            elseif c == '百' then total = total + (cur == 0 and 1 or cur) * 100; cur = 0
            else return nil end
        end
        return total + cur
    end
    local function okTr(r) return r and (M.loaded == 'ja' or not find(r, CJK)) and r or nil end
    -- s with its colour codes kept, numbers (and the pairs' {n}{n+1}) as placeholders in reading order -> template
    local function keyed(s, pairList)
        local nt = M.nt
        if not nt then return nil end
        local codes, args, n = {}, {}, 0
        local key = gsub(s, '%[[%x%-/biusBIUS]*%]', function(c)
            if #codes >= 60 then return c end
            codes[#codes + 1] = c; return '\1' .. char(#codes + 64) .. '\2'
        end)
        key = gsub(key, '[\0030-9][0-9]*', function(d)
            if d == '\3' then
                local p = table.remove(pairList, 1)
                args[n + 1], args[n + 2] = p[1], p[2]; n = n + 2
                return '{' .. (n - 2) .. '}{' .. (n - 1) .. '}'
            end
            args[n + 1] = d; n = n + 1; return '{' .. (n - 1) .. '}'
        end)
        key = gsub(key, '\1(.)\2', function(c) return codes[byte(c) - 64] end)
        local tr = nt[key]
        return tr and (gsub(tr, '{([0-9]+)}', function(d) return args[tonumber(d) + 1] or '' end))
    end
    local function colourPairs(s)
        if not find(s, '%[%x%x%x%x%x%x') then return nil end
        local list, bad = {}, false
        local k = gsub(s, '(%[%x%x%x%x%x%x%x?%x?%])([^%[%]]-)(%[%-%])', function(c, name, e)
            if not find(name, CJK) then return nil end
            local tn = okTr(translate(name))
            if not tn then bad = true; return nil end
            list[#list + 1] = {c, tn}
            return '\3' .. e
        end)
        if bad or #list == 0 then return nil end
        return okTr(keyed(k, list))
    end
    local function viaNum(p) return find(p, '[0-9]') and keyed(p, {}) or nil end
    local function piece(p) local ex = M.ex; return okTr(ex and ex[p] or viaNum(p)) end
    local PUNCT = {['，'] = ', ', ['：'] = ': ', ['；'] = '; ', ['（'] = '(', ['）'] = ')', ['！'] = '!', ['？'] = '?', ['、'] = ', '}
    local NOSPACE = {ja = true, th = true}
    local function segment(s)
        if #s > 180 or find(s, '\n', 1, true) then return nil end
        local chars = {}
        for c in s:gmatch(CHAR) do chars[#chars + 1] = c end
        local n = #chars
        if n > 60 then return nil end
        local memo = {}
        local function go(i)
            if i > n then return {} end
            if memo[i] ~= nil then return memo[i] end
            local res = false
            for j = math.min(n, i + 23), i, -1 do
                local p = table.concat(chars, '', i, j)
                local _, cj = gsub(p, CJK, '')
                if cj >= 2 or cj == 1 and find(p, '[0-9]') then
                    local r = piece(p)
                    local rest = r and go(j + 1)
                    if rest then res = {{r, true}}; for x = 1, #rest do res[x + 1] = rest[x] end; break end
                end
            end
            if not res and not find(chars[i], CJK) then
                local rest = go(i + 1)
                if rest then res = {{chars[i], false}}; for x = 1, #rest do res[x + 1] = rest[x] end end
            end
            memo[i] = res
            return res
        end
        local list = go(1)
        if not list then return nil end
        local out, pieces, prevTr, raw = {}, 0, false, false
        for _, it in ipairs(list) do
            local txt, tr = it[1], it[2]
            if tr then
                pieces = pieces + 1
                local last = out[#out]
                if prevTr and not NOSPACE[M.loaded] and last and not find(last, '%s$') and not find(txt, '^[%s%p]') then out[#out + 1] = ' ' end
                -- (rv1116: Latin text the game had already put next to the Chinese, "组织要塞争夺战Loading Resources")
                if not prevTr and not NOSPACE[M.loaded] and last and find(last, '[%w]$') and find(txt, '^[%w\128-\255]') then out[#out + 1] = ' ' end
            else
                if find(txt, '%S') then raw = true end
                if PUNCT[txt] and M.loaded ~= 'ja' then txt = PUNCT[txt] end
                local last = out[#out]
                if prevTr and not NOSPACE[M.loaded] and last and find(last, '[%w\128-\255]$') and find(txt, '^%a') then out[#out + 1] = ' ' end
            end
            out[#out + 1] = txt; prevTr = tr
        end
        if pieces < 2 and not (pieces == 1 and raw) then return nil end
        return (gsub(table.concat(out), '  +', ' '))
    end
    M.segment = segment
    -- r71 (NRT đợt 33, thử lại r70): the 团队副本 hall's 规则 box in 修罗 mode is one label, the score line of the C# literal
    -- "             当前{0}积分:[FFCC00]{1}[-]\n" (5-native-text-01) then the rules (5-misc-01, server reply 50606850). No entry
    -- held the whole, the newline path looked every line and template up in the ~1 KB text (the box froze ~25 s on the
    -- device) and the rules stayed Chinese. The whole is put in the number table (the first lookup, viaNumbers) for
    -- each rules text x team name, the score as {0}; no pattern is compiled.
    do
        local ex, nt = M.ex, M.nt
        local head = nt and nt['             当前{0}积分:[FFCC00]{1}[-]\n']
        if ex and head then
            local function numKey(s)
                local codes, n = {}, 0
                local k = gsub(s, '%[[%x%-/biusBIUS]*%]', function(c) codes[#codes + 1] = c; return '\1' .. string.char(#codes + 32) .. '\2' end)
                if #codes > 90 then return nil end
                k = gsub(k, '%d+', function() n = n + 1; return '{' .. (n - 1) .. '}' end)
                return (gsub(k, '\1(.)\2', function(c) return codes[string.byte(c) - 32] end))
            end
            local BASE = {'佩恩入侵', '忍界大战', '尾兽战场', '十尾人柱力', '轮墓边狱'}
            local added = 0
            for zh, tr in pairs(ex) do
                if type(zh) == 'string' and #zh > 200 and find(zh, '^1[、.]') and find(zh, '团', 1, true) then
                    for _, b in ipairs(BASE) do
                        if find(zh, b, 1, true) then
                            for _, name in ipairs({b, b .. '修罗', b .. '普通'}) do
                                local tn = ex[name] or translate(name)
                                if tn and tn ~= '' and not find(tn, '[\228-\233]') then
                                    local key = numKey('             当前' .. name .. '积分:[FFCC00]0[-]\n' .. zh)
                                    if key and find(key, '{0}', 1, true) and not nt[key] then
                                        local h = gsub(head, '{(%d)}', function(d) return d == '0' and tn or '{0}' end)
                                        -- (the zh line is centred by 13 spaces; a longer translated line wrapped on them)
                                        h = gsub(h, '^ +', ''); if M.loaded ~= 'ja' then h = gsub(h, ':(%[%x+%])', ': %1') end
                                        nt[key] = h .. tr
                                        added = added + 1
                                    end
                                end
                            end
                        end
                    end
                end
            end
            M.r71 = added
        end
    end
    function M.fb(s)
        local ok, r = pcall(function()
            -- bpticket1217 (owner 17/12, iOS 忍法帖 main view with a 豪华续杯券: "忍法帖25元立减券 / 2027年第I季使用" stayed
            -- Chinese): the season line of the newer bundles reads "第I季" / "第Ⅰ季" (Latin or Roman numeral, with or without 赛);
            -- the pack has "<year>年第Ⅰ赛季使用". Each part is looked up, the separator (line break, "\n", spaces) kept.
            do
                local y, rn = match(s, '(%d%d%d%d)年第%s*([IVXⅠⅡⅢⅣ]+)%s*赛?季使用$')
                if y then
                    local R = ({I = 'Ⅰ', II = 'Ⅱ', III = 'Ⅲ', IV = 'Ⅳ'})[rn] or rn
                    local line = okTr(translate(y .. '年第' .. R .. '赛季使用'))
                    local pre = string.sub(s, 1, (find(s, y .. '年第', 1, true) or 1) - 1)
                    local body, sep = match(pre, '^(.-)(\\n)$')
                    if not body then body, sep = match(pre, '^(.-)(%s*)$') end
                    local tb = body == '' and '' or okTr(translate(body))
                    if line and tb then return tb .. sep .. line end
                end
            end
            -- d33 r87 (12/12): team-dungeon NPC bubbles (阿斯玛 "击败可降低金角银角\n的封印之力 ！") carry a space / line
            -- break between the Chinese or before the full-width "！"; a text with no Latin letter or digit is looked up again
            -- without its whitespace (ASCII and U+3000).
            do
                if not find(s, '[%a%d]') then
                    local j = gsub(gsub(s, '%s+', ''), '\227\128\128', '')
                    if j ~= s and find(j, '[\228-\233]') then local t = okTr(translate(j)); if t then return t end end
                end
            end
            -- d33 r522 (Tiểu sử tab, NinjaFetterDetailView): the game shows main_biography .. "\n[ffcc00]" .. minor_biography
            -- (ninjaFetterBiography) in one label; both are exact entries, the joined text never matched (stayed Chinese)
            do
                local main, col, minor = match(s, '^(.-)\n(%[%x%x%x%x%x%x%])(【.-】)$')
                if main and find(main, '[\228-\233]') then
                    local a, b = okTr(translate(main)), okTr(translate(minor))
                    if a and b then return a .. '\n' .. col .. b end
                end
            end
            -- ngoc1206: the 玉石商店 Đổi Ngọc box "共兑换[ffcc00]" .. n .. name .. "，是否兑换?" showed
            -- "Tổng đã đổi22Ngọc": "[-] " goes between the count and the name, then the template
            -- 共兑换[ffcc00]{0}[-] {1}，是否兑换? (ngoc1206b, 1-tit1206; the fragments if it misses)
            do
                local n, nm = match(s, '^共兑换(%[%x%x%x%x%x%x%]%s*%d+)(.-)，是否兑换%?$')
                if n then
                    nm = gsub(nm, '^%[%-%]', '')
                    if nm ~= '' and not find(nm, '^%s') then return translate('共兑换' .. n .. '[-] ' .. nm .. '，是否兑换?') end
                end
            end
            -- dot27 r317: Act_1319 "您已拥有%s，转化成%d%s" (owned costume -> 星钻): the name and the coin are exact
            -- entries but the template's {1}{2} (a count then a CJK name) never matches; both looked up here
            do
                local nm, n, coin = match(s, '^您已拥有(.+)，转化成(%d+)(.+)$')
                local tr = nm and M.nt and M.nt['您已拥有{0}，转化成{1}{2}']
                if tr then
                    local a, c = okTr(translate(nm)), okTr(translate(coin))
                    if a and c then
                        if not NOSPACE[M.loaded] and M.loaded ~= 'ja' then tr = gsub(tr, '{1}{2}', '{1} {2}') end
                        local args = {a, n, c}
                        return (gsub(tr, '{([0-9])}', function(d) return args[tonumber(d) + 1] or '' end))
                    end
                end
            end
            -- dot28 r35: rune socket messages with (coloured) rune names inside; each name is an exact entry, looked up here
            for _, c in ipairs(M.CJKT) do
                local caps = {match(s, c[1])}
                local tr = caps[1] and M.nt and M.nt[c[2]]
                if tr then
                    local args = {}
                    for i, v in ipairs(caps) do args[i] = okTr(translate(v)); if not args[i] then tr = nil; break end end
                    if tr then return (gsub(tr, '{([0-9])}', function(d) return args[tonumber(d) + 1] or '' end)) end
                end
            end
            -- (qa1209) the rune tip's level / power line, "等级:  I阶     战力:  6780" (CharmInfoView/LS)
            do
                local lv, cp = match(s, '^等级[:：]%s*(.-)%s+战力[:：]%s*(%S+)%s*$')
                if lv then
                    local a, b, c = okTr(translate('等级:')), okTr(translate('战力:')), okTr(translate(lv)) or (not find(lv, '[\228-\233]') and lv)
                    if a and b and c then return a .. ' ' .. c .. '     ' .. b .. ' ' .. cp end
                end
            end
            -- dot28 r137: 忍具精炼 popup "[colour]<tool name>[-]为您拥有的最高级忍具，\n…是否继续精炼？": the tail from
            -- "[-]" is an exact entry, the name another; the whole never matched (name + head stayed Chinese)
            do
                local pre, nm, rest
                for _, k in ipairs({'最高级忍具', '唯一究忍具'}) do
                    if not pre then pre, nm, rest = match(s, '^(%[%x+%])(.-)(%[%-%]为您拥有的' .. k .. '.*)$') end
                    if not pre then nm, rest = match(s, '^(.-)(为您拥有的' .. k .. '.*)$'); pre = nm and '' end
                end
                if pre and nm ~= '' then
                    local a = okTr(translate(nm))
                    local b = okTr(translate(rest)) or (pre == '' and okTr(translate('[-]' .. rest)))
                    if not b then -- 唯一究忍具 variant: "[-]为您拥有的唯一究忍具(" .. type .. ")，[\n][fc3f14]精炼将消耗当前的忍具[-]，是否继续精炼？"
                        local r2 = pre == '' and ('[-]' .. rest) or rest
                        local h, typ, tl = match(r2, '^(%[%-%]为您拥有的唯一究忍具%()(.-)(%).*)$')
                        if h then
                            local A, B = okTr(translate(h)), okTr(translate(typ)) or (not find(typ, '[\228-\233]') and typ)
                            local C = okTr(translate(tl))
                            if not C then
                                local body = match(tl, '^%)，\\n(.*)$') or match(tl, '^%)，(.*)$')
                                local Cb = body and okTr(translate(body))
                                if Cb then C = (M.loaded == 'ja' and ')、' or ((M.loaded == 'ko' or M.loaded == 'th') and ')' or '),')) .. '\n' .. Cb end -- one-line ResizeFreely label overflowed the box
                            end
                            if A and not NOSPACE[M.loaded] and M.loaded ~= 'ja' and M.loaded ~= 'ko' then A = gsub(A, '([^%s])%($', '%1 (') end
                            if A and B and C then b = A .. B .. C end
                        end
                    end
                    if a and b then
                        if pre == '' then b = gsub(b, '^%[%-%]', '') end
                        if not NOSPACE[M.loaded] and M.loaded ~= 'ja' and M.loaded ~= 'ko' and not find(b, '^%[%-%]%s') then b = gsub(b, '^(%[%-%])', '%1 ') end
                        return pre .. a .. b
                    end
                end
            end
            local t = colourPairs(s)
            if t then return t end
            -- qa1115: a colour opened and never closed ("[3E312A]您在…请查收。", the mail body): the text after it looked up
            local c, rest = match(s, '^(%[%x%x%x%x%x%x%])(.+)$')
            if c and not find(rest, '[-]', 1, true) and find(rest, CJK) then
                local tr = okTr(translate(rest)); if tr then return c .. tr end
            end
            if find(s, '第', 1, true) then
                local d = gsub(s, '第([^%z\1-\127]+)', function(run)
                    local num, i = '', 1
                    for c in run:gmatch(CHAR) do if CN[c] or c == '十' or c == '百' then num = num .. c; i = i + #c else break end end
                    local v = num ~= '' and cnum(num)
                    if v then return '第' .. v .. sub(run, i) end
                end)
                if d ~= s then t = translate(d); if t then return t end
                    -- (lang1201: "国服巅峰第二千手柱间", the profile fight title: board + 第{0} + ninja, joined)
                    t = segment(d); if t then return t end
                end
            end
            -- several lines: each line looked up on its own (with these rules too); all of them or nothing
            if find(s, '\n', 1, true) then
                local out = {}
                for line in (s .. '\n'):gmatch('([^\n]*)\n') do
                    local r = line
                    if find(line, CJK) then r = okTr(translate(line)); if not r then return nil end end
                    out[#out + 1] = r
                end
                return table.concat(out, '\n')
            end
            return segment(s)
        end)
        if ok then return r end
        warn('fb', r)
    end
end

-- 2026-11-15 voice1115 (user: the chat mic works): voice messages without Tencent GVoice. The game's own flow is kept
-- (ChatVoiceButton press / hold / drag-out cancel, the record panel, ChatVoiceRecorder.onUploadCompleted building
-- "{voice:<s>:<id>:0}" and ChatUtils.SendMessage, the voice bubbles); only the GVoice steps are replaced:
--   GVoiceManager.ReqRecordAudioPerm → Android RECORD_AUDIO permission; ChatVoiceRecorder.Start / Stop → MediaRecorder
--   (AMR-NB file) + POST /local-game/voice; GVoiceManager.DownloadRecordedFile → GET /local-game/voice/<id> (cached);
--   ChatVoicePlayer.Play / Stop → MediaPlayer. Hooks are void / object returns only (an int return cannot be hooked).
do
    local V = {rec = nil, play = nil}
    M.voice = V
    local AJ, J = CS.UnityEngine.AndroidJNI, CS.UnityEngine.AndroidJNIHelper
    local function now() return UE.Time.unscaledTime end
    local function vlog(...) if M.voiceLog ~= false then pcall(UE.Debug.Log, 'NarutoVoice ' .. table.concat({...}, ' ')) end end
    -- vperm0: the file-level tip() is out of reach down here (it was nil: every voice tip was silently dropped)
    local function tip(s) pcall(function() CS.KH.UIAPI.ShowMsgTip(s) end) end
    local function vtip(zh) pcall(function() tip(translate and translate(zh) or zh) end) end
    local function dir()
        local d = UE.Application.temporaryCachePath .. '/naruto-voice'
        pcall(CS.System.IO.Directory.CreateDirectory, d)
        return d
    end
    -- int-argument Java calls: AndroidJavaObject.Call boxes a Lua integer as Int64 ("(J)V" lookup), so ints go by JNI.
    local function callInt(obj, name, value)
        local mid = J.GetMethodID(obj:GetRawClass(), name, '(I)V')
        local args = CS.System.Array.CreateInstance(typeof(CS.UnityEngine.jvalue), 1)
        local v = CS.UnityEngine.jvalue(); v.i = value; args:SetValue(v, 0)
        AJ.CallVoidMethod(obj:GetRawObject(), mid, args)
        if AJ.ExceptionOccurred() ~= CS.System.IntPtr.Zero then AJ.ExceptionClear(); error('java ' .. name) end
    end
    local function callBool(obj, name)
        local mid = J.GetMethodID(obj:GetRawClass(), name, '()Z')
        local r = AJ.CallBooleanMethod(obj:GetRawObject(), mid, CS.System.Array.CreateInstance(typeof(CS.UnityEngine.jvalue), 0))
        if AJ.ExceptionOccurred() ~= CS.System.IntPtr.Zero then AJ.ExceptionClear(); return false end
        return r
    end
    local function callIntR(obj, name)
        local mid = J.GetMethodID(obj:GetRawClass(), name, '()I')
        local r = AJ.CallIntMethod(obj:GetRawObject(), mid, CS.System.Array.CreateInstance(typeof(CS.UnityEngine.jvalue), 0))
        if AJ.ExceptionOccurred() ~= CS.System.IntPtr.Zero then AJ.ExceptionClear(); return 0 end
        return r
    end
    local function release(o, ...) if o then for _, m in ipairs({...}) do pcall(function() o:Call(m) end) end; pcall(function() o:Dispose() end) end end
    local function session() return (NARUTO_LOCAL_LOGIN or {}).sessionToken end
    local function request(method, path, body)
        local r = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. path, method)
        if body then r.uploadHandler = UE.Networking.UploadHandlerRaw(body); r:SetRequestHeader('Content-Type', 'audio/mp4') end
        r.downloadHandler = UE.Networking.DownloadHandlerBuffer()
        r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(session() or ''))
        r.timeout = 20
        return r
    end
    -- DataTuple<enChatResult, int> (the recorder's reply) made by reflection: xLua has no generic class syntax here.
    local DT
    local function tuple(code, err)
        local ok, r = pcall(function()
            if DT == nil then
                local g, all = nil, CS.System.AppDomain.CurrentDomain:GetAssemblies()
                for i = 0, all.Length - 1 do g = g or all[i]:GetType('KH.DataTuple`2') end
                DT = g:MakeGenericType(typeof(CS.KH.enChatResult), typeof(CS.System.Int32))
            end
            local o = CS.System.Activator.CreateInstance(DT)
            o.Data1 = code; o.Data2 = err or 0
            return o
        end)
        if ok then return r end
        vlog('tuple', tostring(r)); return nil
    end
    local REC, PLAY, GV = CS.KH.ChatVoiceRecorder, CS.KH.ChatVoicePlayer, CS.KH.GVoiceManager

    -- mic1213 (user: "Làm mic iOS"): iOS has no JNI, UnityEngine.Microphone is stripped and GVoice is not initialised, so
    -- the IPA carries shinobi_voice.dylib (backend/tools/ios/native/shinobi_voice.c): Application.OpenURL('shinobivoice://…')
    -- is caught on the main thread (hello / perm / ask / start?path= / meter / stop / cancel / play?path= / pstate / pstop),
    -- each reply in Documents/shinobi-voice.txt. iOS cannot encode or play AMR, so every new voice is AAC in .m4a, on
    -- Android too (MediaRecorder MPEG_4/AAC); the server takes both. Older IPAs have no dylib: the mic says to update.
    local IOS = UE.Application.platform == UE.RuntimePlatform.IPhonePlayer
    local NV = {}
    V.ios, V.native = IOS, NV
    if IOS then
        local statePath = UE.Application.persistentDataPath .. '/shinobi-voice.txt'
        function NV.enc(x) return (tostring(x):gsub('[^%w%-%._~]', function(c) return string.format('%%%02X', c:byte()) end)) end
        function NV.cmd(c, q)
            pcall(CS.System.IO.File.Delete, statePath)
            if not pcall(UE.Application.OpenURL, 'shinobivoice://' .. c .. (q and ('?' .. q) or '')) then return '' end
            local ok, t = pcall(CS.System.IO.File.ReadAllText, statePath)
            return ok and tostring(t) or ''
        end
        function NV.ready()
            if NV.ok == nil and (NV.retry or 0) <= now() then
                if NV.cmd('hello') == 'hello 1' then NV.ok = true
                else NV.tries = (NV.tries or 0) + 1; NV.retry = now() + 2; if NV.tries >= 3 then NV.ok = false end end
                vlog('ios bridge', tostring(NV.ok), tostring(NV.tries))
            end
            return NV.ok == true
        end
    end
    local UPDATE_TIP = {vi = 'Hãy cập nhật bản iOS mới nhất để dùng tin nhắn thoại', en = 'Update to the latest iOS version to use voice messages',
        th = 'โปรดอัปเดตเป็นเวอร์ชัน iOS ล่าสุดเพื่อใช้ข้อความเสียง', id = 'Perbarui ke versi iOS terbaru untuk memakai pesan suara',
        ms = 'Kemas kini ke versi iOS terkini untuk menggunakan mesej suara', pt = 'Atualize para a versão mais recente do iOS para usar mensagens de voz',
        ja = 'ボイスメッセージを使うには最新のiOS版に更新してください', ko = '음성 메시지를 사용하려면 최신 iOS 버전으로 업데이트하세요',
        zh = '请更新到最新的iOS版本以使用语音消息'}
    local OLD_TIP = {vi = 'Tin nhắn thoại cũ này không phát được trên iOS', en = 'This older voice message cannot be played on iOS',
        th = 'ข้อความเสียงเก่านี้เล่นบน iOS ไม่ได้', id = 'Pesan suara lama ini tidak dapat diputar di iOS',
        ms = 'Mesej suara lama ini tidak boleh dimainkan pada iOS', pt = 'Esta mensagem de voz antiga não pode ser reproduzida no iOS',
        ja = 'この古いボイスメッセージはiOSでは再生できません', ko = '이 이전 음성 메시지는 iOS에서 재생할 수 없습니다',
        zh = '该旧版语音无法在iOS上播放'}
    local function ltip(t) pcall(function() tip(t[M.tc] or t.en) end) end

    -- ---- record ----
    -- (user 17/11: a press with only silence is not sent; a pause between words still is) MediaRecorder.getMaxAmplitude
    -- (0..32767, the peak since the last call) is read every frame; a voice reaches a few thousand, a quiet room a few hundred.
    V.SILENT = V.SILENT or 1500
    local function peek(r)
        if r.ios then -- (one bridge call each 0.1 s: AVAudioRecorder keeps the peak since start)
            local t = now()
            if (r.mt or 0) > t then return end
            r.mt = t + 0.1
            local a = tonumber(string.match(NV.cmd('meter'), '^meter (%-?%d+)')) or 0
            if a > r.peak then r.peak = a end
            return
        end
        local a = callIntR(r.mr, 'getMaxAmplitude'); if a > r.peak then r.peak = a end
    end
    local SILENT_TIP = {vi = 'Không nghe thấy tiếng nói, tin nhắn thoại chưa được gửi', en = 'No voice detected, the voice message was not sent',
        zh = '未检测到声音，语音未发送'}
    local function stopRecorder()
        local r = V.rec; V.rec = nil
        if r == nil then return nil end
        if r.ios then
            local pk = tonumber(string.match(NV.cmd('stop'), '^stop (%-?%d+)'))
            r.ok = pk ~= nil and pk >= 0
            if pk and pk > r.peak then r.peak = pk end
            return r
        end
        pcall(peek, r)
        local ok = pcall(function() r.mr:Call('stop') end)
        release(r.mr, 'release')
        r.ok = ok
        return r
    end
    local function onStart(args)
        vlog('start')
        local self, context = args[0], args[1]
        if context == nil then return tuple(1) end
        stopRecorder()
        local path = dir() .. '/rec.m4a'
        pcall(CS.System.IO.File.Delete, path)
        if IOS then
            local max = 15
            pcall(function() if REC.MaxSeconds > 0 and REC.MaxSeconds < max then max = REC.MaxSeconds end end)
            local res = NV.ready() and NV.cmd('start', 'path=' .. NV.enc(path)) or 'no bridge'
            if res ~= 'rec 1' then vlog('start failed', res); return tuple(13, -1) end
            V.rec = {ios = true, path = path, t0 = now(), self = self, max = max, peak = 0}
            self.mCurrContext = context; self.mCurrentPath = path; self.mCurrSecs = 0
            self.mIsCanceled = false; self.mCompleteStatus = 0; self.mCurrState = 1
            vlog('recording', path)
            return tuple(0)
        end
        local mr
        local ok, e = pcall(function()
            mr = CS.UnityEngine.AndroidJavaObject('android.media.MediaRecorder')
            callInt(mr, 'setAudioSource', 1)  -- MIC
            callInt(mr, 'setOutputFormat', 2) -- MPEG_4 (mic1213: AAC, playable on iOS; was AMR_NB)
            callInt(mr, 'setAudioEncoder', 3) -- AAC
            callInt(mr, 'setAudioChannels', 1)
            callInt(mr, 'setAudioSamplingRate', 16000)
            callInt(mr, 'setAudioEncodingBitRate', 24000)
            mr:Call('setOutputFile', path)
            mr:Call('prepare'); mr:Call('start')
        end)
        if not ok then release(mr, 'release'); vlog('start failed', tostring(e)); return tuple(13, -1) end
        local max = 15 -- (the original client's limit; user 17/11: keep it)
        pcall(function() if REC.MaxSeconds > 0 and REC.MaxSeconds < max then max = REC.MaxSeconds end end)
        V.rec = {mr = mr, path = path, t0 = now(), self = self, max = max, peak = 0}
        pcall(callIntR, mr, 'getMaxAmplitude') -- (the first call starts the count)
        self.mCurrContext = context; self.mCurrentPath = path; self.mCurrSecs = 0
        self.mIsCanceled = false; self.mCompleteStatus = 0; self.mCurrState = 1
        vlog('recording', path)
        return tuple(0)
    end
    local function upload(self, path, secs)
        local data = CS.System.IO.File.ReadAllBytes(path)
        local r = request('POST', '/local-game/voice', data)
        V.upload = r
        r:SendWebRequest():completed('+', function(_)
            local ok, e = pcall(function()
                local code = r.responseCode
                local fid = code == 200 and string.match(r.downloadHandler.text or '', '"id"%s*:%s*"(%x+)"')
                local sv = tonumber(string.match(r.downloadHandler.text or '', '"seconds"%s*:%s*(%d+)'))
                if fid == nil then
                    vlog('upload failed', tostring(code)); vtip('语音发送失败，请稍后再试')
                    pcall(function() self:_ClearImmediate() end)
                    return
                end
                self.mCurrSecs = sv or secs
                self.mVoiceMode = 1
                self.mCompleteStatus = 2 -- the record part is done: onUploadCompleted adds 1 and sends at 3
                self.mCurrState = 3
                -- cache the own file for an instant replay
                pcall(CS.System.IO.File.Copy, path, dir() .. '/' .. fid .. '.m4a', true)
                self:onUploadCompleted(true, 0, path, fid)
                vlog('sent', fid, tostring(self.mCurrSecs))
            end)
            if not ok then vlog('upload error', tostring(e)) end
            V.upload = nil
            pcall(function() r:Dispose() end)
        end)
    end
    local MIC_TIP = {vi = 'Chưa có quyền micro: hãy cho phép ghi âm cho game trong Cài đặt của máy', en = 'No microphone permission: allow the game to record audio in your phone Settings',
        th = 'ไม่มีสิทธิ์ใช้ไมโครโฟน: โปรดอนุญาตให้เกมบันทึกเสียงในการตั้งค่าของเครื่อง', id = 'Tidak ada izin mikrofon: izinkan game merekam audio di Pengaturan ponsel',
        ms = 'Tiada kebenaran mikrofon: benarkan permainan merakam audio dalam Tetapan telefon', pt = 'Sem permissão de microfone: permita que o jogo grave áudio nas Configurações do celular',
        ja = 'マイクの権限がありません。端末の設定でゲームの録音を許可してください', ko = '마이크 권한이 없습니다. 휴대폰 설정에서 게임의 녹음을 허용하세요',
        zh = '没有麦克风权限，请在手机设置中允许游戏录音'}
    local function micTip() pcall(function() tip(MIC_TIP[M.tc] or MIC_TIP.en) end) end
    local function onStop(args)
        vlog('stop', tostring(args[1]))
        local self = args[0]
        local r = stopRecorder()
        if r == nil then
            -- vperm0: no recording (RECORD_AUDIO not granted: the press only asked for it). tuple(14) made the game toast
            -- "语音服务异常(0)" on every press once the player had denied it (Android no longer shows the dialog): end quietly,
            -- and from the second ask on say what is missing.
            vlog('stop: no recorder', tostring(V.permAskN), tostring(M.micGranted and M.micGranted())); self.mCurrState = 0
            pcall(function() self:_ClearImmediate() end)
            -- (shown a moment later, once the permission activity, which opens even when it shows nothing, has closed)
            if (V.permAskN or 0) > 1 and M.micGranted and not M.micGranted() then V.tipAt = now() + 0.8 end
            -- vtap: a quick tap with the permission granted never started the recorder (the game starts it only after a
            -- hold), and ending quietly showed nothing at all ("pressing the mic does nothing"): answer as a press too
            -- short, so the game says so as it does for a hold under a second.
            if M.micGranted and M.micGranted() then return tuple(15) end
            return tuple(0)
        end
        local secs = math.floor(now() - r.t0 + 0.5)
        if secs > r.max then secs = r.max end
        if self.mIsCanceled or not r.ok then -- TryStop always passes force=true; TryCancel sets mIsCanceled
            vlog('stop: discard', tostring(self.mIsCanceled), tostring(r.ok))
            pcall(CS.System.IO.File.Delete, r.path)
            pcall(function() self:_ClearImmediate() end)
            return tuple(0)
        end
        if secs < 1 then
            vlog('stop: too short')
            pcall(function() self:_ClearImmediate() end)
            return tuple(15)
        end
        vlog('stop: peak', tostring(r.peak))
        if r.peak < V.SILENT then
            pcall(CS.System.IO.File.Delete, r.path)
            pcall(function() self:_ClearImmediate() end)
            pcall(function() tip(SILENT_TIP[M.tc] or SILENT_TIP.en) end)
            return tuple(0)
        end
        self.mCurrState = 2
        local ok, e = pcall(upload, self, r.path, secs)
        if not ok then vlog('upload', tostring(e)); vtip('语音发送失败，请稍后再试'); pcall(function() self:_ClearImmediate() end); return tuple(14) end
        return tuple(0)
    end

    -- ---- permission ----
    local PERM = 'android.permission.RECORD_AUDIO'
    -- rtvperm: UnityEngine.Android.Permission is not in this game's Unity (the pcall failed and counted as granted), so
    -- RECORD_AUDIO was never asked for on a fresh install: recording failed (setAudioSource) and nothing was sent. The
    -- activity's own checkSelfPermission / requestPermissions by JNI (API 23+). nil = unknown (JNI failed).
    local function micPerm(ask)
        local AJ = CS.UnityEngine.AndroidJNI
        local Z = CS.System.IntPtr.Zero
        local jv = typeof(CS.UnityEngine.jvalue)
        local refs, res = {}, nil
        local function ref(x) refs[#refs + 1] = x; return x end
        local ok, e = pcall(function()
            local up = ref(AJ.FindClass('com/unity3d/player/UnityPlayer'))
            local act = ref(AJ.GetStaticObjectField(up, AJ.GetStaticFieldID(up, 'currentActivity', 'Landroid/app/Activity;')))
            local ac = ref(AJ.FindClass('android/app/Activity'))
            if AJ.ExceptionOccurred() ~= Z or act == Z then error('activity') end
            local s = ref(AJ.NewStringUTF(PERM))
            if ask then
                local arr = ref(AJ.NewObjectArray(1, ref(AJ.FindClass('java/lang/String')), s))
                local m = AJ.GetMethodID(ac, 'requestPermissions', '([Ljava/lang/String;I)V')
                if AJ.ExceptionOccurred() ~= Z or m == Z then error('requestPermissions') end
                local a = CS.System.Array.CreateInstance(jv, 2)
                local v1 = CS.UnityEngine.jvalue(); v1.l = arr; a:SetValue(v1, 0)
                local v2 = CS.UnityEngine.jvalue(); v2.i = 7301; a:SetValue(v2, 1)
                AJ.CallVoidMethod(act, m, a)
                res = true
            else
                local m = AJ.GetMethodID(ac, 'checkSelfPermission', '(Ljava/lang/String;)I')
                if AJ.ExceptionOccurred() ~= Z or m == Z then error('checkSelfPermission') end
                local a = CS.System.Array.CreateInstance(jv, 1)
                local v = CS.UnityEngine.jvalue(); v.l = s; a:SetValue(v, 0)
                res = AJ.CallIntMethod(act, m, a) == 0
            end
            if AJ.ExceptionOccurred() ~= Z then error('call') end
        end)
        if not ok then pcall(AJ.ExceptionClear); vlog('perm jni', tostring(e)); res = nil end
        for _, x in ipairs(refs) do if x and x ~= Z then pcall(AJ.DeleteLocalRef, x) end end
        return res
    end
    local function granted()
        if IOS then return NV.ready() and string.find(NV.cmd('perm'), 'grnt', 1, true) ~= nil end
        local ok, g = pcall(CS.UnityEngine.Android.Permission.HasUserAuthorizedPermission, PERM)
        if ok then return g end
        local j = micPerm(false)
        if j == nil then return true end -- unknown: let the recorder try (and fail with its own tip)
        return j
    end
    local function askPerm()
        if IOS then NV.cmd('ask'); return end
        if pcall(CS.UnityEngine.Android.Permission.RequestUserPermission, PERM) then return end
        micPerm(true)
    end
    M.micGranted, M.micAsk = granted, askPerm
    local function onPerm(args)
        local cb = args[0] -- static ReqRecordAudioPerm(Action grantedCallBack)
        if IOS and not NV.ready() then ltip(UPDATE_TIP); return end
        vlog('perm', tostring(granted()), tostring(cb))
        if granted() then if cb then cb() end; return end
        askPerm()
        V.permAskN = (V.permAskN or 0) + 1
        V.permAsk = now() -- the press is over by the time the user answers: the next press records
    end

    -- ---- download / play ----
    local function onDownload(args)
        local fid, cb = args[1], args[2]
        local path = dir() .. '/' .. tostring(fid) .. '.m4a'
        if CS.System.IO.File.Exists(path) then if cb then cb(true, 0, path, fid) end; return end
        if type(fid) ~= 'string' or not string.match(fid, '^%x+$') then if cb then cb(false, -1, '', fid or '') end; return end
        local r = request('GET', '/local-game/voice/' .. fid)
        V.download = r
        r:SendWebRequest():completed('+', function(_)
            local ok = pcall(function()
                if r.responseCode == 200 then
                    CS.System.IO.File.WriteAllBytes(path, r.downloadHandler.data)
                    if cb then cb(true, 0, path, fid) end
                else
                    vlog('download', tostring(r.responseCode)); vtip('语音加载失败，请稍后再试')
                    if cb then cb(false, r.responseCode, '', fid) end
                end
            end)
            V.download = nil
            pcall(function() r:Dispose() end)
        end)
    end
    local function stopPlayer()
        local p = V.play; V.play = nil
        if p and p.ios then NV.cmd('pstop') elseif p then release(p.mp, 'stop', 'release') end
    end
    local function playing(p)
        if not p.ios then return callBool(p.mp, 'isPlaying') end
        local t = now()
        if (p.pt or 0) <= t then p.pt = t + 0.25; p.on = NV.cmd('pstate') == 'pstate 1' end
        return p.on
    end
    local function onPlay(args)
        local self, param = args[0], args[1]
        stopPlayer()
        local info = param and param.data
        local fid = info and info.Url
        local path = fid and (dir() .. '/' .. fid .. '.m4a')
        if path == nil or not CS.System.IO.File.Exists(path) then vtip('语音加载失败，请稍后再试'); return end
        if IOS then
            local okh, b = pcall(CS.System.IO.File.ReadAllBytes, path) -- (xLua hands byte[] back as a Lua string)
            if okh and type(b) == 'string' and string.sub(b, 1, 5) == '#!AMR' then ltip(OLD_TIP); return end -- Android voices before mic1213
            local res = NV.ready() and NV.cmd('play', 'path=' .. NV.enc(path)) or 'no bridge'
            if string.sub(res, 1, 6) ~= 'play 1' then vlog('play failed', res); vtip('语音加载失败，请稍后再试'); return end
            V.play = {ios = true, self = self, t0 = now(), len = (info.Length or 15) + 1.5, on = true, pt = now() + 0.25}
            self.mCurrParam = param; self.mIsCurrPlaying = true
            local ev = CS.KH.KHEvent('EVT_VOICE_PLAY'); ev.data = param
            pcall(function() self:dispatchEvent(ev) end)
            return
        end
        local mp
        local ok, e = pcall(function()
            mp = CS.UnityEngine.AndroidJavaObject('android.media.MediaPlayer')
            mp:Call('setDataSource', path); mp:Call('prepare'); mp:Call('start')
        end)
        if not ok then release(mp, 'release'); vlog('play failed', tostring(e)); vtip('语音加载失败，请稍后再试'); return end
        V.play = {mp = mp, self = self, t0 = now(), len = (info.Length or 15) + 1.5}
        self.mCurrParam = param; self.mIsCurrPlaying = true
        local ev = CS.KH.KHEvent('EVT_VOICE_PLAY'); ev.data = param
        pcall(function() self:dispatchEvent(ev) end)
    end
    local function onPlayStop(args)
        local self = args[0]
        stopPlayer()
        local b = PLAY._Stop_1x140
        PLAY._Stop_1x140 = nil
        local ok, e = pcall(function() self:Stop(args[1] == true) end) -- the game's own bookkeeping + EVT_VOICE_STOP
        PLAY._Stop_1x140 = b
        if not ok then vlog('stop', tostring(e)) end
    end

    function V.step()
        local t = now()
        local r = V.rec
        if r then
            local secs = math.floor(t - r.t0)
            pcall(function() r.self.mCurrSecs = secs end)
            pcall(peek, r)
            if secs >= r.max and not r.auto then -- what the game's _CountDown does at MaxSeconds
                r.auto = true
                pcall(function() r.self:dispatchEvent(CS.KH.KHEvent('EVT_RECORD_AUTOSTOP')) end)
            end
        end
        local p = V.play
        if p and t - p.t0 > 0.5 and (t - p.t0 > p.len or not playing(p)) then
            local self = p.self
            pcall(function() self:TryStop() end)
            if V.play == p then stopPlayer() end
        end
    end

    local ok, e = pcall(function()
        for _, c in ipairs({REC, PLAY, GV, CS.KH.ChatMessageInfo}) do xlua.private_accessible(c) end
        hooks.vStart = CS.ILRuntime.ILBridge(function(args) local ok2, r = pcall(onStart, args); if ok2 then return r end; vlog('onStart', tostring(r)); return tuple(13, -1) end)
        hooks.vStop = CS.ILRuntime.ILBridge(function(args) local ok2, r = pcall(onStop, args); if ok2 then return r end; vlog('onStop', tostring(r)); return tuple(14, -1) end)
        hooks.vPerm = CS.ILRuntime.ILBridge(function(args) local ok2, r = pcall(onPerm, args); if not ok2 then vlog('perm', tostring(r)) end end)
        hooks.vDown = CS.ILRuntime.ILBridge(function(args) local ok2, r = pcall(onDownload, args); if not ok2 then vlog('download', tostring(r)) end end)
        hooks.vPlay = CS.ILRuntime.ILBridge(function(args) local ok2, r = pcall(onPlay, args); if not ok2 then vlog('play', tostring(r)) end end)
        hooks.vPStop = CS.ILRuntime.ILBridge(function(args) local ok2, r = pcall(onPlayStop, args); if not ok2 then vlog('pstop', tostring(r)) end end)
        REC._Start_1x14 = hooks.vStart; REC._Stop_1x140 = hooks.vStop
        GV._ReqRecordAudioPerm_1x137 = hooks.vPerm; GV._DownloadRecordedFile_2x159 = hooks.vDown
        PLAY._Play_1x117 = hooks.vPlay; PLAY._Stop_1x140 = hooks.vPStop
    end)
    if not ok then warn('voice hooks', e) else vlog('hooks installed') end
    -- stt1213 (user: "các nút mic trong đây sử dụng được chưa"): the chat bar has two mics, SendGroupUI.VoiceButton (voice
    -- message, VoiceMode 1) and VoiceToTextButton (VoiceMode 2: GVoice records, uploads, then Tencent's SpeechToText turns
    -- it into text, ChatVoiceRecorder.onTransLateCompleted). There is no speech-to-text service here (it only sent a second
    -- kind of voice message), so the VoiceMode 2 button is hidden whenever it is shown; the grey mic stays for voice
    -- messages. (Hidden a frame later: a GameObject cannot be deactivated inside its own OnEnable.)
    local okb, eb = pcall(function()
        local CVB = CS.ChatVoiceButton
        xlua.private_accessible(CVB)
        hooks.vBtnEn = CS.ILRuntime.ILBridge(function(args)
            local self = args[0]
            CVB._OnEnable_x = nil
            local ok2, e2 = pcall(function() self:OnEnable() end)
            CVB._OnEnable_x = hooks.vBtnEn
            if not ok2 then vlog('btn enable', tostring(e2)) end
            pcall(function() if self.VoiceMode == 2 then V.hide = V.hide or {}; V.hide[#V.hide + 1] = self end end)
        end)
        CVB._OnEnable_x = hooks.vBtnEn
        V.CVB = CVB
    end)
    if not okb then warn('voice btn hook', eb) end
    -- vhook1213 (user: "giữ mic cũng không lên" on shinobi): a later hook install for GVoiceManager (seen on the release APK
    -- with the shinobi patch, after the zone login) replaces ours on its static ILBridge fields: ReqRecordAudioPerm went
    -- back to GVoice, its callback never came, so ChatVoiceButton.StartVoice never reached ChatVoiceRecorder.Start (no
    -- record panel, no tip). ChatVoiceRecorder / ChatVoicePlayer kept ours. Put ours back once a second while they differ.
    V.own = ok and {{GV, '_ReqRecordAudioPerm_1x137', hooks.vPerm}, {GV, '_DownloadRecordedFile_2x159', hooks.vDown},
        {REC, '_Start_1x14', hooks.vStart}, {REC, '_Stop_1x140', hooks.vStop}, {PLAY, '_Play_1x117', hooks.vPlay},
        {PLAY, '_Stop_1x140', hooks.vPStop}} or {}
    if V.CVB then V.own[#V.own + 1] = {V.CVB, '_OnEnable_x', hooks.vBtnEn} end
    function M.ownHooks(list, log)
        for _, h in ipairs(list) do
            local okg, cur = pcall(function() return h[1][h[2]] end)
            if okg and cur ~= h[3] and h[3] ~= nil then
                local oks = pcall(function() h[1][h[2]] = h[3] end)
                if not h.told then h.told = true; log('hook back', h[2], tostring(oks)) end
            end
        end
    end
    local tickPrev = M.tick
    function M.tick()
        tickPrev()
        local t = now()
        if (V.ownAt or 0) <= t then V.ownAt = t + 1; pcall(M.ownHooks, V.own, vlog) end
        if V.hide then
            local list = V.hide; V.hide = nil
            for _, b in ipairs(list) do pcall(function() b.gameObject:SetActive(false) end) end
        end
        if V.rec or V.play then local ok3, e3 = pcall(V.step); if not ok3 then vlog('step', tostring(e3)); stopPlayer() end end
        if V.tipAt and now() >= V.tipAt then V.tipAt = nil; micTip() end
    end
end

-- 2026-12-12 rtv1212 (user: "xem lại các micro trong game đã làm hết chưa, chưa làm thì làm đủ"): 实时语音 (real-time voice)
-- without GVoice. The game's own rooms stay: GVoiceManager.JoinRTRoom(JoinReq) of the 组队 / 羁绊 / 秘境 / 通关 / 挑战 / 3v3
-- rooms, the team-dungeon battle bars (TeamDungeon5/6), "Guild_<id>" of GuildVoiceRTMgr (组织语音), KHVoiceGroup and
-- JoinRangeRoom of the scene voice. Their mic / speaker buttons keep using MicState / SpeakerState (the player's prefs);
-- what is replaced: the room join / quit (answered through the native OnJoinRoomComplete / OnQuitRoomComplete, so the game's
-- callbacks and events run as with GVoice), the engine mic / speaker switches (openMic … return true), and the audio:
-- android.media.AudioRecord 8 kHz → μ-law → POST /local-game/rtvoice/up, GET …/down (long poll) → AudioTrack per speaker.
-- The login reply's 115 open_real_time_voice = 1 (server rtv1212) turns the feature on as on the original server.
do
    local GV = CS.KH.GVoiceManager
    local AJ, J = CS.UnityEngine.AndroidJNI, CS.UnityEngine.AndroidJNIHelper
    local R = {rooms = {}, tracks = {}}
    M.rtv = R
    local function now() return UE.Time.unscaledTime end
    local function rlog(...) if M.voiceLog ~= false then pcall(UE.Debug.Log, 'NarutoRTV ' .. table.concat({...}, ' ')) end end
    local function tip(s) pcall(function() CS.KH.UIAPI.ShowMsgTip(s) end) end -- (vperm0: the file-level one is out of reach)
    local TIPS = {
        mic = {vi = 'Không mở được micro, hãy kiểm tra quyền ghi âm', en = 'Could not open the microphone, check the recording permission',
            th = 'ไม่สามารถเปิดไมโครโฟนได้ โปรดตรวจสอบสิทธิ์การบันทึกเสียง', id = 'Mikrofon tidak dapat dibuka, periksa izin perekaman',
            ms = 'Mikrofon tidak dapat dibuka, semak kebenaran rakaman', pt = 'Não foi possível abrir o microfone, verifique a permissão de gravação',
            ja = 'マイクを開けませんでした。録音の権限を確認してください', ko = '마이크를 열 수 없습니다. 녹음 권한을 확인하세요',
            zh = '无法打开麦克风，请检查录音权限'},
        lost = {vi = 'Mất kết nối phòng thoại, đang kết nối lại…', en = 'Voice room connection lost, reconnecting…',
            th = 'การเชื่อมต่อห้องเสียงขาดหาย กำลังเชื่อมต่อใหม่…', id = 'Koneksi ruang suara terputus, menyambung ulang…',
            ms = 'Sambungan bilik suara terputus, menyambung semula…', pt = 'Conexão da sala de voz perdida, reconectando…',
            ja = 'ボイスルームとの接続が切れました。再接続しています…', ko = '음성 채팅방 연결이 끊겼습니다. 다시 연결하는 중…',
            zh = '语音房间连接中断，正在重新连接…'},
    }
    local function rtip(k) pcall(function() tip((TIPS[k] or {})[M.tc] or TIPS[k].en) end) end

    -- ---- JNI helpers (ints must go by JNI: AndroidJavaObject boxes Lua numbers as Int64) ----
    local jv = typeof(CS.UnityEngine.jvalue)
    local function args(...)
        local list = {...}
        local a = CS.System.Array.CreateInstance(jv, #list)
        for i, x in ipairs(list) do
            local v = CS.UnityEngine.jvalue()
            if type(x) == 'number' then v.i = x else v.l = x end
            a:SetValue(v, i - 1)
        end
        return a
    end
    local function check(what) if AJ.ExceptionOccurred() ~= CS.System.IntPtr.Zero then AJ.ExceptionClear(); error('java ' .. what) end end
    local CLS, MID = {}, {}
    local function cls(name)
        if CLS[name] == nil then
            local l = AJ.FindClass(name); check('class ' .. name)
            CLS[name] = AJ.NewGlobalRef(l); AJ.DeleteLocalRef(l)
        end
        return CLS[name]
    end
    local function mid(c, name, sig, static)
        local k = c .. '.' .. name .. sig -- per class: AudioTrack and AudioRecord share stop()V / release()V
        if MID[k] == nil then MID[k] = static and AJ.GetStaticMethodID(cls(c), name, sig) or AJ.GetMethodID(cls(c), name, sig); check(k) end
        return MID[k]
    end
    local function new(c, sig, a)
        local l = AJ.NewObject(cls(c), mid(c, '<init>', sig), a); check('new ' .. c)
        local g = AJ.NewGlobalRef(l); AJ.DeleteLocalRef(l)
        return g
    end
    local function free(o) if o and o ~= CS.System.IntPtr.Zero then pcall(AJ.DeleteGlobalRef, o) end end

    -- ---- μ-law (G.711), 14-bit input ----
    local ENC, DEC = nil, {}
    local schar, sbyte = string.char, string.byte
    local function tables()
        if ENC then return end
        ENC = {}
        for i = 0, 255 do
            local u = 255 - i
            local sign, exp, man = u & 0x80, (u >> 4) & 7, u & 15
            local s = (((man << 3) + 0x84) << exp) - 0x84
            if sign ~= 0 then s = -s end
            if s < 0 then s = s + 65536 end
            DEC[schar(i)] = schar(s & 255, s >> 8)
        end
        for v = 0, 16383 do -- v = (sample >> 2) + 8192
            local s = (v - 8192) * 4
            local sign = 0
            if s < 0 then s = -s; sign = 0x80 end
            s = s + 0x84; if s > 32767 then s = 32767 end
            local exp, mask = 7, 0x4000
            while exp > 0 and (s & mask) == 0 do exp = exp - 1; mask = mask >> 1 end
            local man = (s >> (exp + 3)) & 15
            ENC[v] = schar(~(sign | (exp << 4) | man) & 255)
        end
    end
    local peak = 0
    local function encode(pcm)
        peak = 0
        return (string.gsub(pcm, '(.)(.)', function(lo, hi)
            local s = sbyte(hi) * 256 + sbyte(lo)
            if s >= 32768 then s = s - 65536 end
            local a = s < 0 and -s or s
            if a > peak then peak = a end
            return ENC[s // 4 + 8192]
        end))
    end
    local function decode(u) return (string.gsub(u, '.', DEC)) end

    -- ---- microphone: AudioRecord(MIC 1 / VOICE_COMMUNICATION 7, 8000, MONO 16, PCM_16BIT 2, bytes) ----
    local RATE, CHUNK = 8000, 0.25
    R.VAD = R.VAD or 1200
    local function micOpen()
        if R.mic then return true end
        local ok, e = pcall(function()
            local min = AJ.CallStaticIntMethod(cls('android/media/AudioRecord'), mid('android/media/AudioRecord', 'getMinBufferSize', '(III)I', true), args(RATE, 16, 2)); check('min')
            local size = math.max(min * 4, RATE * 2)
            local o = new('android/media/AudioRecord', '(IIIII)V', args(7, RATE, 16, 2, size))
            if AJ.CallIntMethod(o, mid('android/media/AudioRecord', 'getState', '()I'), args()) ~= 1 then free(o); error('state') end
            AJ.CallVoidMethod(o, mid('android/media/AudioRecord', 'startRecording', '()V'), args()); check('start')
            local l = AJ.NewByteArray(size); local arr = AJ.NewGlobalRef(l); AJ.DeleteLocalRef(l)
            R.mic = {o = o, arr = arr, size = size, buf = {}, n = 0, hang = 0}
        end)
        if not ok then rlog('mic failed', tostring(e)); R.micFail = now(); rtip('mic'); return false end
        rlog('mic on'); return true
    end
    local function micClose()
        local m = R.mic; R.mic = nil
        if m == nil then return end
        pcall(function() AJ.CallVoidMethod(m.o, mid('android/media/AudioRecord', 'stop', '()V'), args()); check('stop') end)
        pcall(function() AJ.CallVoidMethod(m.o, mid('android/media/AudioRecord', 'release', '()V'), args()); check('release') end)
        free(m.o); free(m.arr)
        rlog('mic off')
    end
    local function micRead()
        local m = R.mic
        -- read(byte[], off, size, READ_NON_BLOCKING 1)
        local n = AJ.CallIntMethod(m.o, mid('android/media/AudioRecord', 'read', '([BIII)I'), args(m.arr, 0, m.size, 1)); check('read')
        if n and n > 0 then
            local all = AJ.FromByteArray(m.arr)
            m.buf[#m.buf + 1] = string.sub(all, 1, n); m.n = m.n + n
        end
    end

    -- ---- playback: one AudioTrack(STREAM_MUSIC 3, 8000, MONO 4, PCM_16BIT 2, bytes, MODE_STREAM 1) per speaker ----
    local function track(member)
        local t = R.tracks[member]
        if t then return t end
        local ok, e = pcall(function()
            local size = RATE * 2
            local o = new('android/media/AudioTrack', '(IIIIII)V', args(3, RATE, 4, 2, size, 1))
            AJ.CallVoidMethod(o, mid('android/media/AudioTrack', 'play', '()V'), args()); check('play')
            t = {o = o, last = 0}
            R.tracks[member] = t
        end)
        if not ok then rlog('track failed', tostring(e)); return nil end
        return t
    end
    local function trackWrite(t, pcm)
        local l = AJ.ToByteArray(pcm)
        pcall(function() AJ.CallIntMethod(t.o, mid('android/media/AudioTrack', 'write', '([BIII)I'), args(l, 0, #pcm, 1)); check('write') end)
        AJ.DeleteLocalRef(l)
    end
    local function tracksClose(all)
        for k, t in pairs(R.tracks) do
            if all or now() - t.last > 20 then
                pcall(function() AJ.CallVoidMethod(t.o, mid('android/media/AudioTrack', 'stop', '()V'), args()); check('tstop') end)
                pcall(function() AJ.CallVoidMethod(t.o, mid('android/media/AudioTrack', 'release', '()V'), args()); check('trel') end)
                free(t.o); R.tracks[k] = nil
            end
        end
    end
    local SILENCE = string.rep('\0', math.floor(RATE * 2 * 0.25)) -- 250 ms ahead of a new burst: absorbs the network jitter
    local function play(member, ulaw)
        if not R.speaker then return end
        local t = track(member)
        if t == nil then return end
        if now() - t.last > 1 then trackWrite(t, SILENCE) end
        t.last = now(); R.heard = now()
        trackWrite(t, decode(ulaw))
    end

    -- ---- relay ----
    local function web(method, path, body, ctype)
        local r = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. path, method)
        if body then r.uploadHandler = UE.Networking.UploadHandlerRaw(body); r:SetRequestHeader('Content-Type', ctype or 'application/octet-stream') end
        r.downloadHandler = UE.Networking.DownloadHandlerBuffer()
        local tok = (NARUTO_LOCAL_LOGIN or {}).sessionToken
        if tok and string.sub(path, 1, 21) == '/local-game/rtvoice/j' then r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(tok)) end
        r.timeout = 10
        return r
    end
    local function u32(s, i) local a, b, c, d = sbyte(s, i, i + 3); return a + b * 256 + c * 65536 + d * 16777216 end
    local function down(room)
        if room.dl or not room.ticket or room.gone then return end
        local r = web('GET', '/local-game/rtvoice/down?t=' .. room.ticket .. '&c=' .. tostring(room.cursor or 0))
        room.dl = r
        r:SendWebRequest():completed('+', function(_)
            local ok, e = pcall(function()
                if r.responseCode == 410 then room.ticket = nil; room.rejoin = now() + 1; return end
                if r.responseCode ~= 200 then room.fail = (room.fail or 0) + 1; room.wait = now() + math.min(5, room.fail); return end
                room.fail = 0
                local s = r.downloadHandler.data
                if type(s) ~= 'string' or #s < 4 then return end
                room.cursor = u32(s, 1)
                local i = 5
                while i + 5 <= #s do
                    local member = u32(s, i); local len = sbyte(s, i + 4) + sbyte(s, i + 5) * 256
                    play(member, string.sub(s, i + 6, i + 5 + len))
                    i = i + 6 + len
                end
            end)
            if not ok then rlog('down', tostring(e)) end
            room.dl = nil
            pcall(function() r:Dispose() end)
        end)
    end
    local function up(room, data)
        if room.ul or not room.ticket then return false end
        local r = web('POST', '/local-game/rtvoice/up?t=' .. room.ticket, data)
        room.ul = r
        r:SendWebRequest():completed('+', function(_)
            if r.responseCode == 410 then room.ticket = nil; room.rejoin = now() + 1 end
            room.ul = nil
            pcall(function() r:Dispose() end)
        end)
        return true
    end
    local function join(room)
        if room.jr or room.gone then return end
        local r = web('POST', '/local-game/rtvoice/join', room.name, 'text/plain')
        room.jr = r
        r:SendWebRequest():completed('+', function(_)
            local ok, e = pcall(function()
                local t, member = string.match(r.downloadHandler.text or '', '^(%x+) (%d+)')
                if r.responseCode == 200 and t then
                    local first = room.member == nil
                    room.ticket, room.member, room.cursor, room.fail = t, tonumber(member), 0, 0
                    rlog('joined', room.name, t:sub(1, 6))
                    if first and room.onJoin then room.onJoin(true, room.member) end
                else
                    rlog('join failed', room.name, tostring(r.responseCode))
                    if room.member == nil then
                        if room.onJoin then room.onJoin(false, 0) end
                        room.gone = true
                    else room.rejoin = now() + 3; rtip('lost') end
                end
            end)
            if not ok then rlog('join', tostring(e)) end
            room.jr = nil
            pcall(function() r:Dispose() end)
        end)
    end
    local function leave(kind)
        local room = R.rooms[kind]
        R.rooms[kind] = nil
        if room == nil then return end
        room.gone = true
        if room.ticket then local r = web('POST', '/local-game/rtvoice/leave?t=' .. room.ticket, ''); pcall(function() r:SendWebRequest() end) end
        rlog('left', room.name)
    end

    -- ---- the game's side (GVoiceManager) ----
    local CODE = CS.gcloud_voice.GCloudVoiceCompleteCode
    local function zero() return CS.gcloud_voice.GCloudVoiceErr.__CastFrom(0) end -- a boxed enum unboxes as int (int returns)
    local function onJoinRT(args_)
        local self, req = args_[0], args_[1]
        if req == nil then return end
        local name = tostring(req.roomName)
        local old = R.rooms.rt
        if old and old.name == name and old.member then
            rlog('join again', name); pcall(function() self:OnJoinRoomComplete(CODE.GV_ON_JOINROOM_SUCC, name, old.member) end); return
        end
        if old then leave('rt') end
        self.joinRoomReq = req
        tables()
        local room = {name = name, kind = 'rt'}
        room.onJoin = function(ok, member)
            if R.rooms.rt ~= room then return end
            local done, e = pcall(function() self:OnJoinRoomComplete(ok and CODE.GV_ON_JOINROOM_SUCC or CODE.GV_ON_JOINROOM_SVR_ERR, name, member) end)
            if not done then rlog('OnJoinRoomComplete', tostring(e)); pcall(function() req:DoJoinCallback(ok and 8193 or 8195) end) end
            if not ok then R.rooms.rt = nil; pcall(function() self.joinRoomReq = nil end) end
        end
        R.rooms.rt = room
        rlog('join', name, tostring(req.roomType))
        join(room)
    end
    local function onQuitRT(args_)
        local self = args_[0]
        local room = R.rooms.rt
        leave('rt')
        local name = room and room.name or ''
        local done, e = pcall(function() self:OnQuitRoomComplete(CODE.GV_ON_QUITROOM_SUCC, name, room and room.member or 0) end)
        if not done then
            rlog('OnQuitRoomComplete', tostring(e))
            local req = self.joinRoomReq
            self.joinRoomReq = nil
            if req then pcall(function() req:DoQuitCallback(8198) end) end
        end
        pcall(function() self.joinRoomReq = nil end)
        return zero()
    end
    local function onRole(args_)
        local self, role = args_[0], args_[1]
        local req = self.joinRoomReq
        if req == nil then return end
        req.role = role
        if R.rooms.rt then R.rooms.rt.audience = tostring(role):find('AUDIENCE') ~= nil end
        local done = pcall(function() self:OnChangeRoleComplete(CODE.GV_ON_ROLE_SUCC, req.roomName, R.rooms.rt and R.rooms.rt.member or 0, role) end)
        if not done then pcall(function() req:DoChangeRoleCallback(8200) end) end
    end
    local function onJoinRange(args_)
        local self, name = args_[0], tostring(args_[1])
        local old = R.rooms.range
        if old and old.name == 'R_' .. name then return end
        if old then leave('range') end
        tables()
        local room = {name = 'R_' .. name, kind = 'range'}
        room.onJoin = function(ok)
            if R.rooms.range ~= room then return end
            if ok then pcall(function() self._RangeRoomName = name end) else R.rooms.range = nil end
            local done, e = pcall(function() self:HandleRangeRoomJoinComplete(ok and CODE.GV_ON_JOINROOM_SUCC or CODE.GV_ON_JOINROOM_SVR_ERR, name) end)
            if not done then rlog('HandleRangeRoomJoinComplete', tostring(e)) end
        end
        R.rooms.range = room
        rlog('join range', name)
        join(room)
    end
    local function onQuitRange(args_)
        local self = args_[0]
        leave('range')
        pcall(function() self._RangeRoomName = nil end)
        return zero()
    end
    local function inRT() local r = R.rooms.rt; return r ~= nil and r.member ~= nil and not r.gone end

    -- ---- per frame ----
    local nextState, nextUp = 0, 0
    function R.step()
        local t = now()
        if t >= nextState then
            nextState = t + 0.25
            local any = next(R.rooms) ~= nil
            local micOn, spk = false, false
            if any then
                local inst = GV.Inst
                pcall(function() micOn = inst.MicState == true end)
                pcall(function() spk = inst.SpeakerState == true end)
                local rt = R.rooms.rt
                if rt and rt.audience then micOn = false end
            end
            R.speaker = spk
            local granted = true
            if M.micGranted then local ok, g = pcall(M.micGranted); if ok then granted = g end end
            -- rtvperm: the mic switch is on but RECORD_AUDIO was never granted (a fresh install of the released APK): ask
            -- for it here, every 20 s while the switch stays on; from the second ask on say why nothing is sent.
            if micOn and not granted and t - (R.permAsk or -99) > 20 then
                R.permAsk = t; rlog('ask permission')
                if M.micAsk then pcall(M.micAsk) end
                if R.permAsked then rtip('mic') end
                R.permAsked = true
            end
            if micOn and granted and not R.mic and t - (R.micFail or -99) > 10 then micOpen() elseif not (micOn and granted) and R.mic then micClose() end
            if not any then tracksClose(true) else tracksClose(false) end
            for _, room in pairs(R.rooms) do
                if not room.ticket and not room.jr and room.member and t >= (room.rejoin or 0) then join(room) end
            end
        end
        for _, room in pairs(R.rooms) do if t >= (room.wait or 0) then down(room) end end
        local m = R.mic
        if m then
            local ok, e = pcall(micRead)
            if not ok then rlog('read', tostring(e)); micClose(); R.micFail = t; return end
            if t >= nextUp and m.n >= RATE * 2 * CHUNK * 0.8 then
                nextUp = t + CHUNK
                local pcm = table.concat(m.buf); m.buf = {}; m.n = 0
                if #pcm > RATE * 2 then pcm = string.sub(pcm, -RATE * 2) end -- never more than 1 s behind
                local u = encode(pcm)
                -- voice activity (with a 0.6 s hang-over); while others are heard the threshold triples (speaker echo)
                local vad = R.VAD * ((t - (R.heard or -9) < 0.4) and 3 or 1)
                if peak >= vad then m.hang = t + 0.6 end
                if t < m.hang then
                    for _, room in pairs(R.rooms) do
                        if room.ticket and not room.gone then
                            -- the relay takes at most 4096 bytes a request (0.5 s): keep the newest while an upload is in flight
                            local d = (room.pend or '') .. u
                            if #d > 4000 then d = string.sub(d, -4000) end
                            if room.ul then room.pend = d else up(room, d); room.pend = nil end
                        end
                    end
                end
            end
        end
    end

    local ok, e = pcall(function()
        xlua.private_accessible(GV); xlua.private_accessible(CS.KH.JoinReq)
        local function bridge(name, f, ret)
            hooks[name] = CS.ILRuntime.ILBridge(function(a)
                local ok2, r = pcall(f, a)
                if not ok2 then rlog(name, tostring(r)); return ret and ret() end
                return r
            end)
            return hooks[name]
        end
        GV._JoinRTRoom_1x119 = bridge('rtJoin', onJoinRT)
        GV._QuitRTRoom_x = bridge('rtQuit', onQuitRT, zero)
        GV._ChangeRole_1x115 = bridge('rtRole', onRole)
        GV._RealJoinRangeRoom_2x117 = bridge('rtRange', onJoinRange)
        GV._QuitRangeRoom_x = bridge('rtRangeQuit', onQuitRange, zero)
        GV._get_IsRunning_x = bridge('rtRunning', function() return (NARUTO_LOCAL_LOGIN or {}).sessionToken ~= nil end, function() return false end)
        GV._get_IsRoomReady_x = bridge('rtReady', function() return inRT() end, function() return false end)
        GV._get_HasNoRoom_x = bridge('rtNoRoom', function() return R.rooms.rt == nil end, function() return true end)
        for _, f in ipairs({'_openMic_x', '_closeMic_x', '_openSpeaker_x', '_closeSpeaker_x'}) do
            GV[f] = bridge('rt' .. f, function() return true end, function() return false end)
        end
    end)
    if not ok then warn('rtv hooks', e) else rlog('hooks installed') end
    -- vhook1213: the same later GVoiceManager install replaced these too (IsRunning false: StartVoice stopped there;
    -- JoinRTRoom back to GVoice): put them back once a second (M.ownHooks of the voice block).
    local rtOwn = {}
    if ok then
        for f, n in pairs({_JoinRTRoom_1x119 = 'rtJoin', _QuitRTRoom_x = 'rtQuit', _ChangeRole_1x115 = 'rtRole',
            _RealJoinRangeRoom_2x117 = 'rtRange', _QuitRangeRoom_x = 'rtRangeQuit', _get_IsRunning_x = 'rtRunning',
            _get_IsRoomReady_x = 'rtReady', _get_HasNoRoom_x = 'rtNoRoom', _openMic_x = 'rt_openMic_x', _closeMic_x = 'rt_closeMic_x',
            _openSpeaker_x = 'rt_openSpeaker_x', _closeSpeaker_x = 'rt_closeSpeaker_x'}) do
            rtOwn[#rtOwn + 1] = {GV, f, hooks[n]}
        end
    end
    local tickPrev = M.tick
    function M.tick()
        tickPrev()
        local t = UE.Time.realtimeSinceStartup
        if M.ownHooks and (R.ownAt or 0) <= t then R.ownAt = t + 1; pcall(M.ownHooks, rtOwn, rlog) end
        if next(R.rooms) ~= nil or R.mic or next(R.tracks) ~= nil then
            local ok3, e3 = pcall(R.step)
            if not ok3 then rlog('step', tostring(e3)) end
        end
    end
end

-- 2026-11-17 (tester sheet đợt 3 #6: "Game chưa xử lý được phản hồi của máy chủ local" on a first stage entry, never seen on
-- the dev device): local-transport.lua counts each reply the game's own callback threw on (transportStats.failed, the
-- command and the exception in lastTransportError) and shows that tip. Each new one is reported to the server
-- (POST /local-game/client-error, logged "client error: account … role …"), at most one a second.
do
    local tick0, nextCheck, seen, pending = M.tick, 0, nil, nil
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextCheck then
            nextCheck = now + 1
            pcall(function()
                if pending ~= nil and pending.isDone then pending:Dispose(); pending = nil end
                local st = NARUTO_LOCAL_LOGIN
                local n = st and st.transportStats and st.transportStats.failed or 0
                if seen == nil or n < seen then seen = n; return end
                if n == seen or pending ~= nil then return end
                seen = n
                if NARUTO_SERVER_URL == nil or not st.sessionToken then return end
                local e = st.lastTransportError or {}
                if e.status == 501 or e.status == 401 then return end -- unsupported background command / session end
                -- hbloop1222: a refused report on top of a refused command only fed the overload (86,392 refused reports in
                -- 3 h): background commands and refusals that are sent again are not reported.
                if e.quiet or (e.status == 429 or e.status == 503) and not tostring(e.error or ''):find(' box', 1, true) then return end
                local text = string.sub(string.format('lang %s reply %s status %s: %s %s', tostring(M.code), tostring(e.command), tostring(e.status or '-'), tostring(e.error or ''), tostring(e.detail or '')), 1, 1800)
                local r = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. '/local-game/client-error', 'POST')
                r.uploadHandler = UE.Networking.UploadHandlerRaw(CS.System.Text.Encoding.UTF8:GetBytes(text))
                r:SetRequestHeader('Content-Type', 'text/plain')
                r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(st.sessionToken))
                r.timeout = 15
                r:SendWebRequest()
                pending = r
            end)
        end
        return tick0(...)
    end
end

-- 2026-11-17 enter1117 (user: ask when entering a server, not at login; every language): one account plays on one device,
-- decided when a device enters a world. The server choice's 开始 runs ConnectorComponent.Connect (local-zone.lua hooks it to
-- the chosen world); before it, the chosen world is asked POST /local-auth/enter {"take":false}. When this account's role is
-- online there from another session an OK / Cancel box asks; OK sends {"take":true} (a newer other session is taken over:
-- the reply's new token replaces this device's) and enters, Cancel stays on the server choice. Any failure enters as before.
do
    local tick0, done = M.tick, false
    local ASK = {
        zh = {'该角色正在其他设备上游戏，进入后对方将被迫下线。是否继续进入？', '已取消进入服务器'},
        vi = {'Nhân vật đang được chơi trên thiết bị khác. Vào máy chủ sẽ khiến thiết bị đó bị thoát. Vẫn vào?', 'Đã hủy vào máy chủ'},
        en = {'This character is being played on another device. Entering will disconnect it. Enter anyway?', 'Entry cancelled'},
        ja = {'このキャラクターは他の端末でプレイ中です。入ると相手は切断されます。続けますか？', '入場をキャンセルしました'},
        ko = {'이 캐릭터는 다른 기기에서 플레이 중입니다. 입장하면 해당 기기는 접속이 종료됩니다. 계속할까요?', '입장을 취소했습니다'},
        th = {'ตัวละครนี้กำลังเล่นอยู่บนอุปกรณ์อื่น หากเข้าเซิร์ฟเวอร์ อุปกรณ์นั้นจะถูกตัดออก เข้าต่อหรือไม่?', 'ยกเลิกการเข้าเซิร์ฟเวอร์แล้ว'},
        id = {'Karakter ini sedang dimainkan di perangkat lain. Masuk sekarang akan mengeluarkan perangkat itu. Tetap masuk?', 'Batal masuk server'},
        ms = {'Watak ini sedang dimainkan pada peranti lain. Masuk sekarang akan mengeluarkan peranti itu. Tetap masuk?', 'Batal masuk pelayan'},
        pt = {'Este personagem está sendo jogado em outro dispositivo. Entrar vai desconectá-lo. Entrar mesmo assim?', 'Entrada cancelada'},
    }
    local function zoneId(st)
        local ok, id = pcall(function() return st.operation.model.selected_zoneid end)
        if ok and id ~= nil then return tonumber(tostring(id)) end
        ok, id = pcall(function() return CS.KH.KHPluginManager.Instance:GetPluginByName('Boot').Model.selected_zoneid end)
        if ok and id ~= nil then return tonumber(tostring(id)) end
        return nil
    end
    -- dev1206: this device's id, so the server never asks about this same device's previous session.
    local device = ''
    pcall(function() device = string.gsub(tostring(CS.UnityEngine.SystemInfo.deviceUniqueIdentifier or ''), '[^%w%-]', '') end)
    local function post(url, token, body, after)
        if device ~= '' then body = string.gsub(body, '}$', ',"device":"' .. device .. '"}') end
        local r = UE.Networking.UnityWebRequest(url .. '/local-auth/enter', 'POST')
        r.downloadHandler = UE.Networking.DownloadHandlerBuffer()
        r.uploadHandler = UE.Networking.UploadHandlerRaw(CS.System.Text.Encoding.UTF8:GetBytes(body))
        r:SetRequestHeader('Content-Type', 'application/json')
        r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(token or ''))
        r.timeout = 8
        r:SendWebRequest():completed('+', function(_)
            local reply
            pcall(function() if r.responseCode == 200 then reply = CS.MiniJSON.Json.Deserialize(r.downloadHandler.text) end end)
            pcall(function() r:Dispose() end)
            after(reply)
        end)
    end
    -- The chosen world's URL (local-zone.lua does the same lookup when it connects); the home URL when unknown.
    local function worldUrl(zone, after)
        local home = NARUTO_HOME_URL or NARUTO_SERVER_URL
        if zone == nil then return after(home) end
        local r = UE.Networking.UnityWebRequest.Get(home .. '/local-game/worlds')
        r.timeout = 8
        r:SendWebRequest():completed('+', function(_)
            local url = home
            pcall(function()
                if r.responseCode ~= 200 then return end
                local worlds = CS.MiniJSON.Json.Deserialize(r.downloadHandler.text):get_Item('worlds')
                for i = 0, worlds.Count - 1 do
                    local w = worlds[i]
                    if tonumber(tostring(w:get_Item('id'))) == zone then
                        local endpoint = tostring(w:get_Item('endpoint') or '')
                        if endpoint ~= '' and NARUTO_PARSE_SERVER_URL ~= nil then
                            local u = NARUTO_PARSE_SERVER_URL(endpoint)
                            if u ~= nil then url = u end
                        end
                    end
                end
            end)
            pcall(function() r:Dispose() end)
            after(url)
        end)
    end
    -- A take-over's new token replaces this device's session (the same fields local-auth.lua's accept sets).
    local function useToken(st, token, expires)
        local old = tostring(st.sessionToken or '')
        st.sessionToken = token
        pcall(function()
            local json = st.sdkJson
            local a, b
            if json and old ~= '' then a, b = find(json, old, 1, true) end
            if a then
                st.sdkJson = sub(json, 1, a - 1) .. token .. sub(json, b + 1)
                st.sdkRecord = CS.GCloud.MSDK.MSDKLoginRet(st.sdkJson)
                pcall(function() st.sdkRecord.tokenExpire = CS.System.DateTimeOffset.Parse(expires):ToUnixTimeSeconds() end)
                CS.KH.DefineExt.AccountInfo = st.sdkRecord
            end
        end)
        UE.PlayerPrefs.SetString('naruto.local.session', token)
        if expires ~= nil then UE.PlayerPrefs.SetString('naruto.local.expires', expires) end
        UE.PlayerPrefs.Save()
    end
    M.tick = function(...)
        local st = NARUTO_LOCAL_LOGIN
        if st and st.enterRestore then
            st.enterRestore = st.enterRestore - 1
            if st.enterRestore <= 0 then
                st.enterRestore = nil
                pcall(function() if st.restoreSession then st.restoreSession() end end)
            end
        end
        if not done and st and st.zoneAdapterInstalled and NARUTO_SERVER_URL ~= nil then
            done = true
            local ok, e = pcall(function()
                local C = CS.ConnectorComponent
                local prev = C._Connect_6x201
                if prev == nil then return end
                hooks.enterAsk = CS.ILRuntime.ILBridge(function(args)
                    local comp, a1, a2, a3, a4, a5 = args[0], args[1], args[2], args[3], args[4], args[5]
                    local function go()
                        C._Connect_6x201 = prev
                        local ok2, e2 = pcall(function() comp:Connect(a1, a2, a3, a4, a5) end)
                        C._Connect_6x201 = hooks.enterAsk
                        if not ok2 then UE.Debug.Log('NarutoEnter connect ' .. tostring(e2)) end
                    end
                    local ok3 = pcall(function()
                        local token = st.sessionToken
                        worldUrl(zoneId(st), function(url)
                            post(url, token, '{"take":false}', function(reply)
                                local online = false
                                pcall(function() online = reply ~= nil and reply:get_Item('online') == true end)
                                if not online then return go() end
                                local t = ASK[M.tc] or ASK.en
                                local shown = pcall(function()
                                    CS.KH.KHUtilForLua.ShowMsgOKCancel(t[1], nil, function()
                                        post(url, token, '{"take":true}', function(r2)
                                            pcall(function()
                                                local nt = r2 and r2:ContainsKey('token') and tostring(r2:get_Item('token'))
                                                if nt and nt ~= '' then useToken(st, nt, tostring(r2:get_Item('expiresUtc'))) end
                                            end)
                                            go()
                                        end)
                                    end, nil, function()
                                        -- (the connect failure returns the game to its login buttons) the saved session is
                                        -- resumed a moment later: the player is back at the server choice.
                                        pcall(function() if a4 ~= nil then a4(-1, t[2]) end end)
                                        st.enterRestore = 45
                                    end)
                                end)
                                if not shown then go() end
                            end)
                        end)
                    end)
                    if not ok3 then go() end
                    return nil
                end)
                C._Connect_6x201 = hooks.enterAsk
            end)
            if not ok then UE.Debug.Log('NarutoEnter hook ' .. tostring(e)) end
        end
        return tick0(...)
    end
end

-- 2026-11-17 srv1117 (user: the server-choice screen looked unfinished): ZoneItem.updateInfo sizes the zone card's name
-- (_zone_name / _zone_nameEx1 / _zone_nameEx2) by its character count for Chinese names; a Latin name ("Konoha", "Suna")
-- then came out squeezed into a blob or laid sideways. After the game's own layout, a non-CJK name is redrawn as one
-- glyph per line in the card's column, shrunk to the column's height when long.
do
    local tick0, done = M.tick, false
    local NAMES = {'_zone_name', '_zone_nameEx1', '_zone_nameEx2'}
    local function raw(label, v)
        local h = CS.UILabel._set_text_1x200; CS.UILabel._set_text_1x200 = nil
        label.text = v
        CS.UILabel._set_text_1x200 = h
    end
    local SIZE = {}
    local function relayout(item)
        -- (a card of the 1-10 / 我的服务器 tabs came with an empty _zone_name and the name only in _zone_nameEx1, which is
        -- not drawn there: the card stayed blank) an empty main label takes the name the game gave Ex1.
        local main, ex = item._zone_name, item._zone_nameEx1
        if main ~= nil and ex ~= nil and tostring(main.text or '') == '' and tostring(ex.text or '') ~= '' then
            raw(main, '[000000]' .. tostring(ex.text) .. '[-]')
        end
        for _, f in ipairs(NAMES) do
            local L, o = item[f], nil
            if L ~= nil then o = SIZE[K(L)] end
            if o and L.height > o[2] then L.overflowMethod = CS.UILabel.Overflow.ShrinkContent; L.height = o[2] end
        end
        if M.trace then
            for _, f in ipairs(NAMES) do
                local L = item[f]
                if L ~= nil and L.gameObject.activeInHierarchy then
                    UE.Debug.Log(string.format('NarutoZone %d %s "%s"', K(L), f, (tostring(L.text or ''):gsub('%s', ''))))
                end
            end
        end
    end
    M.tick = function(...)
        if not done then
            done = true
            local ok, e = pcall(function()
                local Z = CS.KH.ZoneItem
                xlua.private_accessible(Z)
                hooks.zoneItem = CS.ILRuntime.ILBridge(function(args)
                    local self, info, reged = args[0], args[1], args[2]
                    -- (a pooled card kept the previous zone's name or none: M.last skipped the game's set of a text equal
                    -- to the one it last set, after a later pass had changed the label) every set of this update applies.
                    pcall(function()
                        for _, f in ipairs({'_zone_name', '_zone_nameEx1', '_zone_nameEx2'}) do
                            local L = self[f]; if L ~= nil then M.last[K(L)] = nil end
                        end
                    end)
                    -- (the lang layer took the card's names for the prefab's sample name 涡旋鸣人人 and wrote back a stale or
                    -- empty text) the game's update runs with the text hook off: the zone names come from the server in the
                    -- player's language already; the card's other Chinese texts are passed through the hook afterwards.
                    -- (a long Latin name, one letter per line, ran past the card) a name label goes back to the prefab's
                    -- overflow and height before the game's update, and after it shrinks to that height when taller.
                    pcall(function()
                        for _, f in ipairs(NAMES) do
                            local L = self[f]
                            if L ~= nil then
                                local o = SIZE[K(L)]
                                if o == nil then SIZE[K(L)] = {L.overflowMethod, L.height}
                                else L.overflowMethod = o[1]; L.height = o[2] end
                            end
                        end
                    end)
                    local LH = CS.UILabel._set_text_1x200
                    CS.UILabel._set_text_1x200 = nil
                    Z._updateInfo_2x163 = nil
                    local ok2, e2 = pcall(function() self:updateInfo(info, reged) end)
                    Z._updateInfo_2x163 = hooks.zoneItem
                    CS.UILabel._set_text_1x200 = LH
                    if not ok2 then error(e2, 0) end
                    pcall(function()
                        local names = {}
                        for _, f in ipairs(NAMES) do
                            local L = self[f]
                            if L ~= nil then
                                local id = K(L); names[id] = true
                                M.src[id] = nil; M.last[id] = nil
                                local v = M.vert[id]
                                if v then
                                    M.vert[id] = nil
                                    L.rawPivot = v[1]; L.transform.localEulerAngles = v[2]
                                    L.width = v[3]; L.height = v[4]; L.overflowMethod = v[5]
                                    if v[6] then L.transform.localPosition = v[6] end
                                end
                            end
                        end
                        local labs = self.gameObject:GetComponentsInChildren(typeof(CS.UILabel), true)
                        for i = 0, labs.Length - 1 do
                            local L = labs[i]; local id = K(L)
                            local t = tostring(L.text or '')
                            if not names[id] and find(t, '[\228-\233][\128-\191][\128-\191]') then M.last[id] = nil; L.text = t end
                        end
                    end)
                    local ok3, e3 = pcall(relayout, self)
                    if not ok3 then UE.Debug.Log('NarutoZone err ' .. tostring(e3)) end
                end)
                Z._updateInfo_2x163 = hooks.zoneItem
            end)
            if not ok then UE.Debug.Log('NarutoZone hook ' .. tostring(e)) end
        end
        return tick0(...)
    end
end

-- tip1119 (user 19/11: a wide gap in the 经验获取 tip): ActivityTipViewTwoPart places content2 under the divider of its
-- first layout (made for the placeholder text) and puts it back there after FIX.tipTwo moved it, 100 px under content1's
-- real end. Each tip seen by FIX.tipTwo (M.tipTwo) is put back under content1 while it is open (every 0.2 s).
do
    M.tipTwo = M.tipTwo or {}
    local tick0, nextFix = M.tick, 0
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextFix and next(M.tipTwo) ~= nil then
            nextFix = now + 0.2
            for id, label in pairs(M.tipTwo) do
                local ok, live = pcall(function()
                    if not label.gameObject.activeInHierarchy then return true end
                    local c1 = label.transform.parent:Find('content1')
                    local l1 = c1 and c1:GetComponent(typeof(CS.UILabel))
                    if l1 == nil then return true end
                    local y = c1.localPosition.y - l1.height - 16
                    local lp = label.transform.localPosition
                    if M.trace then UE.Debug.Log(format('NarutoLang tipTwoTick y=%.0f want=%.0f h=%d ov=%s pv=%s c1h=%d', lp.y, y, label.height, tostring(label.overflowMethod), tostring(label.pivot), l1.height)) end
                    if math.abs(lp.y - y) > 2 then
                        -- (its anchors pull it back every frame: they update on enable only, the next opening re-anchors)
                        pcall(function() if label.isAnchored then label.updateAnchors = CS.UIRect.AnchorUpdate.OnEnable end end)
                        label.transform.localPosition = UE.Vector3(lp.x, y, lp.z)
                    end
                    return true
                end)
                if not ok or not live then M.tipTwo[id] = nil end
            end
        end
        return tick0(...)
    end
end
-- champtime1206 (NRT: 锦标赛 list): the player-tournament rows (Page1/Grid/ChampionItemN/Time, "[ffcc00]12:30") show the
-- start in the device's zone while the create screen and the detail view add 8 h (Beijing, like the rest of the game:
-- 13:30). The original does the same (674746: 05:00 UTC shown 12:00 in its list on 5556). The label setter hook never
-- sees an ASCII-only text, so M.tick looks twice a second while a ChampionItem row exists and moves a row's "H:MM" to
-- +08. Our text carries the colour in upper case ("[FFCC00]13:30", the same colour to NGUI): a text in that form is ours
-- and is left alone, the game's own (lower case, a recycled row too) is moved. (A row signature did not work: the type
-- column scrolls its text.)
do
    local tick0, nextLook, shift = M.tick, 0, nil
    local function look()
        local first = UE.GameObject.Find('ChampionItem1') or UE.GameObject.Find('ChampionItem2')
        if first == nil then return false end
        local grid = first.transform.parent
        if grid == nil then return false end
        if shift == nil then
            local now = os.time()
            shift = math.floor((8 * 3600 - os.difftime(now, os.time(os.date('!*t', now)))) / 60 + 0.5)
        end
        if shift == 0 then return false end
        for i = 0, grid.childCount - 1 do
            local row = grid:GetChild(i)
            if find(row.name, '^ChampionItem') and row.gameObject.activeInHierarchy then
                local tt = row:Find('Time')
                local lb = tt and tt:GetComponent(typeof(CS.UILabel))
                local v = lb and tostring(lb.text or '') or ''
                local tag, h, m, post = match(v, '^%[(%x+)%](%d%d?):(%d%d)(.*)$')
                if h and tag ~= string.upper(tag) then -- (an all-digit colour cannot be marked: left as the game wrote it)
                    local mins = (tonumber(h) * 60 + tonumber(m) + shift) % 1440
                    lb.text = '[' .. string.upper(tag) .. ']' .. format('%02d:%02d', mins // 60, mins % 60) .. post
                end
            end
        end
        return true
    end
    -- (champpoll1206, NRT: no half-second scene search while the screen is shut) twice a second only while rows exist;
    -- otherwise every 3 s, and at once when M.fixOf meets a ChampionItem row's label (M.champPoke)
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextLook or M.champPoke then
            M.champPoke = nil
            local ok, e = pcall(look)
            if not ok then warn('champ time', e); nextLook = now + 30
            else nextLook = now + (e and 0.5 or 3) end
        end
        return tick0(...)
    end
end
-- 2026-11-21 (user: "ẩn ảnh QR và MASASHI dưới gốc màn hình luôn nhé"): the share screens (招募 GetNinja3DAnimView and the
-- others built on CommonShareContainerLT) show Tencent's QR code (QRCode, sprite erweima) and the Kishimoto/Bandai copyright
-- image (banquanbiao, sprite banquan_1R, under playerInfo/fg). Both are switched off while such a screen is open; checked
-- from M.tick twice a second (the screen's labels are translated once and cached, so M.fixOf does not see a reopening).
do
    local HIDE = {QRCode = 'CommonShareContainerLT', banquanbiao = 'fg'}
    local tick0, nextLook = M.tick, 0
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextLook then
            nextLook = now + 0.5
            for name, parent in pairs(HIDE) do
                pcall(function()
                    local go = UE.GameObject.Find(name)
                    if go ~= nil and go.transform.parent ~= nil and go.transform.parent.name == parent then go:SetActive(false) end
                end)
            end
        end
        return tick0(...)
    end
end
-- comm1121 (user 21/11): the lobby's small house icon (PlayerBarUI …/OthersElementEntry/ElementEntry_weishequ, sprite
-- icon-weishequ-45+45, Tencent's 微社区: UIButton.onClick → MicroCommunityIcon.OnClickURL) becomes our community button.
-- Its own collider is switched off and a child "NarutoCommunityHit" (BoxCollider + UIButton) takes the tap: a row of
-- entries slides out to the right, drawn like the lobby's 活动 entries (comm1121b, user): an icon (UITexture, the server's
-- PNG GET /local-game/community/img/<facebook|discord|zalo>.png, cached per icon) over its name in the lobby font with a
-- dark outline. An entry opens its link in the browser (Application.OpenURL) and closes the row. The links come from
-- GET /local-game/community?lang=<code> (backend CommunityLinkStore, web admin "Link cộng đồng": name, link, icon,
-- languages); asked on every open, the last answer shown at once.
-- comm1121c (user): a dark backdrop behind the row (like the 活动 entries: the lobby atlas's bg-tongyong-shuomingtankuang
-- frame, sliced), the three icons are one shape (circles), and the house keeps its sprite with a caption under it
-- ("Thêm" / More…, like the lobby entries' names) so players see there is something to open.
-- The row closes on a second tap, after 12 s, or when another window covers the lobby. Checked from M.tick once a second.
-- comm1121d (user): a tap anywhere outside the row (and outside the house) closes it too: M.tick watches the press every
-- frame while the row is open and, a frame later, looks at what NGUI pressed (UICamera.selectedObject / hoveredObject).
do
    local C = {links = nil, menu = nil, closeAt = 0, loading = false, tex = {}, texWait = {}, ver = {}}
    local WORD = {
        vi = {'Đang tải liên kết…', 'Chưa có liên kết cộng đồng'},
        en = {'Loading links…', 'No community links yet'},
        zh = {'正在加载链接…', '暂无社区链接'},
        th = {'กำลังโหลดลิงก์…', 'ยังไม่มีลิงก์ชุมชน'},
        id = {'Memuat tautan…', 'Belum ada tautan komunitas'},
        ms = {'Memuatkan pautan…', 'Tiada pautan komuniti lagi'},
        pt = {'Carregando links…', 'Ainda não há links da comunidade'},
        ja = {'リンクを読み込み中…', 'コミュニティのリンクはまだありません'},
        ko = {'링크 불러오는 중…', '아직 커뮤니티 링크가 없습니다'},
    }
    local function word(i) return ((WORD[M.tc] or WORD.en)[i]) end
    local MORE = {vi = 'Thêm', en = 'More', th = 'เพิ่มเติม', id = 'Lainnya', ms = 'Lagi', pt = 'Mais', ja = 'その他', ko = '더보기', zh = '更多'}
    local function toast(s) pcall(function() CS.KH.UIAPI.ShowMsgTip(s) end) end
    local function base() return NARUTO_HOME_URL or NARUTO_SERVER_URL end
    local icon
    -- art1209b (user: "khi bấm vào cộng đồng còn chữ đang tải liên kết"): the last answer is kept on disk
    -- (naruto-community-<lang>.json) and read at load, the icons too (naruto-community-<icon>-<v>.png), so the box opens
    -- at once; the list is still asked again on every open.
    local function cacheFile() return UE.Application.persistentDataPath .. '/naruto-community-' .. tostring(M.code or 'en') .. '.json' end
    local function parse(text)
        local d = CS.MiniJSON.Json.Deserialize(text)
        local list, out = d:get_Item('links'), {}
        for i = 0, (list and list.Count or 0) - 1 do
            local x = list[i]
            local name, url = tostring(x:get_Item('name') or ''), tostring(x:get_Item('url') or '')
            local ic = tostring(x:get_Item('icon') or 'facebook')
            pcall(function() local v = x:get_Item('v'); if v ~= nil then C.ver[ic] = tostring(v) end end)
            if name ~= '' and url:match('^https?://') then out[#out + 1] = {name = name, url = url, icon = ic} end
        end
        C.links = out
        for _, l in ipairs(out) do icon(l.icon, function() end) end
    end
    local function fetch(after)
        if base() == nil then return end
        if C.loading then -- (sup1204: a tap while the list is still coming runs when it is there)
            if after then C.afterQ = C.afterQ or {}; table.insert(C.afterQ, after) end
            return
        end
        C.loading = true
        local r = UE.Networking.UnityWebRequest.Get(base() .. '/local-game/community?lang=' .. tostring(M.code or 'en'))
        r.timeout = 8
        r:SendWebRequest():completed('+', function(_)
            local ok, e = pcall(function()
                if r.responseCode ~= 200 then return end
                local text = r.downloadHandler.text
                parse(text)
                pcall(function() CS.System.IO.File.WriteAllText(cacheFile(), text) end)
            end)
            if not ok then pcall(UE.Debug.Log, 'NarutoCommunity fetch ' .. tostring(e)) end
            C.loading = false
            pcall(function() r:Dispose() end)
            if after then pcall(after) end
            local q = C.afterQ or {}
            C.afterQ = nil
            for _, f in ipairs(q) do pcall(f) end
        end)
    end
    pcall(function() if C.links == nil and CS.System.IO.File.Exists(cacheFile()) then parse(CS.System.IO.File.ReadAllText(cacheFile())) end end)
    local function close()
        if C.menu ~= nil then pcall(function() UE.Object.Destroy(C.menu) end) end
        C.menu = nil
    end
    local function atlasWith(root, name)
        local sps = root:GetComponentsInChildren(typeof(CS.UISprite), true)
        local seen = {}
        for k = 0, sps.Length - 1 do
            local a = sps[k].atlas
            if a ~= nil and not seen[a] then
                seen[a] = true
                if a:GetSprite(name) ~= nil then return a end
            end
        end
    end
    local function fontOf(root)
        local ls = root:GetComponentsInChildren(typeof(CS.UILabel), true)
        for k = 0, ls.Length - 1 do if ls[k].trueTypeFont ~= nil then return ls[k].trueTypeFont end end
        for k = 0, ls.Length - 1 do if ls[k].bitmapFont ~= nil then return nil, ls[k].bitmapFont end end
    end
    -- The icon PNG of a kind (facebook / discord / zalo), downloaded once; after(tex) runs when it is there.
    function icon(kind, after)
        if C.tex[kind] ~= nil then return after(C.tex[kind]) end
        local waiting = C.texWait[kind]
        if waiting then waiting[#waiting + 1] = after; return end
        C.texWait[kind] = {after}
        local disk = UE.Application.persistentDataPath .. '/naruto-community-' .. kind .. '-' .. (C.ver[kind] or '1') .. '.png'
        local function make(bytes)
            local t = UE.Texture2D(2, 2, UE.TextureFormat.RGBA32, false)
            if not pcall(function() UE.ImageConversion.LoadImage(t, bytes) end) then t:LoadImage(bytes) end
            t.wrapMode = UE.TextureWrapMode.Clamp
            t.name = 'NarutoCommunity_' .. kind
            C.tex[kind] = t
        end
        if pcall(function() if CS.System.IO.File.Exists(disk) then make(CS.System.IO.File.ReadAllBytes(disk)) end end) and C.tex[kind] ~= nil then
            local list = C.texWait[kind] or {}
            C.texWait[kind] = nil
            for _, f in ipairs(list) do pcall(f, C.tex[kind]) end
            return
        end
        if base() == nil then C.texWait[kind] = nil; return end
        local r = UE.Networking.UnityWebRequest.Get(base() .. '/local-game/community/img/' .. kind .. '.png?v=' .. (C.ver[kind] or '1'))
        r.timeout = 10
        r:SendWebRequest():completed('+', function(_)
            pcall(function()
                if r.responseCode ~= 200 then return end
                local bytes = r.downloadHandler.data
                make(bytes)
                pcall(function() CS.System.IO.File.WriteAllBytes(disk, bytes) end)
            end)
            pcall(function() r:Dispose() end)
            local list = C.texWait[kind] or {}
            C.texWait[kind] = nil
            if C.tex[kind] ~= nil then for _, f in ipairs(list) do pcall(f, C.tex[kind]) end end
        end)
    end
    local function shaderOf()
        if C.shader ~= nil then return C.shader end
        pcall(function()
            local T = UE.Object.FindObjectsOfType(typeof(CS.UITexture))
            for k = 0, T.Length - 1 do if T[k].shader ~= nil then C.shader = T[k].shader; return end end
        end)
        if C.shader == nil then pcall(function() C.shader = UE.Shader.Find('Unlit/Transparent Colored') end) end
        return C.shader
    end
    -- soc1209 (user 09/12: "khi bấm vào đó nó xổ ra cửa sổ đẹp quá, trong game mình cũng làm vậy"): the links drop out in
    -- a dark gold-edged box like Tencent's 扫码 menu on the login screen (sprite heidi: an arrow on one side, one row per
    -- entry: icon + name, a thin line between rows). heidi holds only two rows, so the box is a texture made here
    -- (rounded, antialiased, the arrow on the left or right, cached by size). Used by the lobby house ("Thêm") and by the
    -- login screen's 扫码 button, which now opens the community links (loginHook below).
    C.boxTex = {}
    local AW, AH = 11, 11
    local function boxTex(w, h, side, rows, rowH)
        rows, rowH = rows or 0, rowH or 0
        local key = w .. 'x' .. h .. side .. 'r' .. rows
        local t = C.boxTex[key]
        if t ~= nil and pcall(function() return t.width end) then return t end
        t = UE.Texture2D(w, h, UE.TextureFormat.RGBA32, false)
        t.wrapMode = UE.TextureWrapMode.Clamp; t.filterMode = UE.FilterMode.Bilinear
        local R, BW = 9, 2
        local er, eg, eb = 0.86, 0.68, 0.34
        local fr, fg, fb, fa = 0.07, 0.05, 0.04, 0.9
        local sqrt, max, min, abs = math.sqrt, math.max, math.min, math.abs
        local x0, x1 = 0, w
        if side == 'right' then x1 = w - AW else x0 = AW end
        local cy, L = h / 2, sqrt(AW * AW + AH * AH)
        local function rect(x, y, inset)
            local a, b, c, d, r = x0 + inset, inset, x1 - inset, h - inset, max(1, R - inset)
            local dx = max(a + r - x, 0, x - (c - r))
            local dy = max(b + r - y, 0, y - (d - r))
            return min(1, max(0, r - sqrt(dx * dx + dy * dy) + 0.5))
        end
        local function tri(x, y, inset, reach)
            local u = side == 'right' and (w - x) or x -- (distance from the tip)
            if u > reach then return 0 end
            local sd = (abs(y - cy) * AW - u * AH) / L
            return min(1, max(0, 0.5 - (sd + inset)))
        end
        -- (art1209e: the lines between rows are drawn into the box (a separate 1-unit texture fell on 1 or 2 screen
        -- pixels by row, user: "đường kẻ dưới fanpage đậm hơn"; a 4-pixel band texture did not draw on 5554):
        -- a soft 2-pixel band, the same on every row)
        local lines = {}
        for k = 1, rows - 1 do lines[#lines + 1] = h - 5 - rowH * k end
        local lx0, lx1 = x0 + 11, x1 - 11
        local cols = CS.System.Array.CreateInstance(typeof(UE.Color), w * h)
        for y = 0, h - 1 do
            local py = y + 0.5
            local band = 0
            for _, ly in ipairs(lines) do band = max(band, min(1, max(0, 1.5 - abs(py - ly)))) end
            for x = 0, w - 1 do
                local px = x + 0.5
                local o = max(rect(px, py, 0), tri(px, py, 0, AW + 1))
                local i = max(rect(px, py, BW), tri(px, py, BW, AW + BW + 1))
                local a = o * (1 - i + fa * i)
                local cr, cg, cb = er + (fr - er) * i, eg + (fg - eg) * i, eb + (fb - eb) * i
                if band > 0 and px >= lx0 and px <= lx1 then
                    local m = 0.42 * band * i
                    cr, cg, cb = cr + (er - cr) * m, cg + (eg - cg) * m, cb + (eb - cb) * m
                end
                cols[y * w + x] = UE.Color(cr, cg, cb, a)
            end
        end
        t:SetPixels(cols); t:Apply(false, true)
        C.boxTex[key] = t
        return t
    end
    -- The box with its tip at the parent's origin; side 'left' = the arrow on the left (the box opens to the right).
    local ROW, ICO, PADX = 46, 30, 14
    local function popup(parent, layer, depth, links, side, ttf, bmf, onPick)
        local n = #links
        local W, H = 200 + AW, n * ROW + 10
        local g = UE.GameObject('NarutoSocialBox')
        g.layer = layer
        g.transform:SetParent(parent, false)
        local fgo = UE.GameObject('Frame')
        fgo.layer = layer
        fgo.transform:SetParent(g.transform, false)
        local ft = fgo:AddComponent(typeof(CS.UITexture))
        pcall(function() local sh = shaderOf(); if sh ~= nil then ft.shader = sh end end)
        ft.mainTexture = boxTex(W, H, side, n, ROW)
        ft.width = W; ft.height = H; ft.depth = depth
        fgo.transform.localPosition = UE.Vector3((side == 'right' and -1 or 1) * W / 2, 0, 0)
        local bw = W - AW
        local bx = side == 'right' and (-W + bw / 2) or (AW + bw / 2)
        local left = -bw / 2 + PADX
        for i, l in ipairs(links) do
            local b = UE.GameObject('NarutoCommunity_' .. i)
            b.layer = layer
            b.transform:SetParent(g.transform, false)
            b.transform.localPosition = UE.Vector3(bx, H / 2 - 5 - ROW * (i - 0.5), 0)
            local tg = UE.GameObject('Icon')
            tg.layer = layer
            tg.transform:SetParent(b.transform, false)
            tg.transform.localPosition = UE.Vector3(left + ICO / 2, 0, 0)
            local ut = tg:AddComponent(typeof(CS.UITexture))
            pcall(function() local sh = shaderOf(); if sh ~= nil then ut.shader = sh end end)
            ut.width = ICO; ut.height = ICO; ut.depth = depth + 1
            icon(l.icon or 'facebook', function(t) pcall(function() ut.mainTexture = t end) end)
            local lgo = UE.GameObject('NarutoText') -- (the name the translation layer leaves alone)
            lgo.layer = layer
            lgo.transform:SetParent(b.transform, false)
            local lw = bw - PADX * 2 - ICO - 10
            lgo.transform.localPosition = UE.Vector3(left + ICO + 10 + lw / 2, 0, 0)
            local lb = lgo:AddComponent(typeof(CS.UILabel))
            if ttf ~= nil then lb.trueTypeFont = ttf elseif bmf ~= nil then lb.bitmapFont = bmf end
            lb.fontSize = 20
            pcall(function() lb.overflowMethod = CS.UILabel.Overflow.ShrinkContent end)
            lb.width = lw; lb.height = 26
            pcall(function() lb.alignment = CS.NGUIText.Alignment.Left end)
            lb.color = UE.Color(1, 0.94, 0.8, 1)
            pcall(function() lb.effectStyle = CS.UILabel.Effect.Outline; lb.effectColor = UE.Color(0.1, 0.06, 0.03, 1) end)
            lb.depth = depth + 2
            lb.text = l.name
            local col = b:AddComponent(typeof(UE.BoxCollider))
            col.size = UE.Vector3(bw - 6, ROW - 2, 1)
            local btn = b:AddComponent(typeof(CS.UIButton))
            btn.tweenTarget = nil
            pcall(function() b:AddComponent(typeof(CS.UIButtonScale)) end)
            local url = l.url
            CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function()
                pcall(UE.Application.OpenURL, url)
                if onPick then onPick() end
            end))
        end
        return g
    end
    local function openRow(entry) -- (comm1121b: the old row of round icons, kept as the fallback of the box)
        close()
        C.entry = entry
        local links = C.links or {}
        if #links == 0 then if not C.loading then toast(word(2)) end; return end
        local bar = entry.transform.root
        local ttf, bmf = fontOf(bar)
        local depth = 300
        pcall(function() depth = entry:GetComponentInChildren(typeof(CS.UISprite), true).depth + 50 end)
        local menu = UE.GameObject('NarutoCommunityMenu')
        menu.layer = entry.layer
        menu.transform:SetParent(entry.transform.parent, false)
        menu.transform.localPosition = entry.transform.localPosition + UE.Vector3(44, 12, 0)
        menu.transform.localScale = UE.Vector3(0.6, 0.6, 1)
        C.menu = menu
        local STEP, ICON = 92, 62 -- (like the lobby's 活动 entries: a ~60 px icon, its name under it)
        local okBand, errBand = pcall(function()
            -- (a texture made at runtime was never drawn by the panel's shader: the lobby atlas's own dark frame instead)
            local g = UE.GameObject('Backdrop')
            g.layer = entry.layer
            g.transform:SetParent(menu.transform, false)
            local sp = g:AddComponent(typeof(CS.UISprite))
            C.bgAtlas = C.bgAtlas or atlasWith(entry.transform.root, 'bg-tongyong-shuomingtankuang')
            sp.atlas = C.bgAtlas; sp.spriteName = 'bg-tongyong-shuomingtankuang'
            pcall(function() sp.type = CS.UISprite.Type.Sliced end)
            sp.width = #links * STEP + 16; sp.height = ICON + 44; sp.depth = depth - 1
            g.transform.localPosition = UE.Vector3(#links * STEP / 2, -10, 0)
        end)
        if not okBand then pcall(UE.Debug.Log, 'NarutoCommunity band ' .. tostring(errBand)) end
        for i, l in ipairs(links) do
            local b = UE.GameObject('NarutoCommunity_' .. i)
            b.layer = entry.layer
            b.transform:SetParent(menu.transform, false)
            b.transform.localPosition = UE.Vector3(STEP / 2 + (i - 1) * STEP, 0, 0)
            local tg = UE.GameObject('Icon')
            tg.layer = entry.layer
            tg.transform:SetParent(b.transform, false)
            local ut = tg:AddComponent(typeof(CS.UITexture))
            pcall(function() local sh = shaderOf(); if sh ~= nil then ut.shader = sh end end)
            ut.width = ICON; ut.height = ICON; ut.depth = depth
            icon(l.icon or 'facebook', function(t) pcall(function() ut.mainTexture = t end) end)
            local lgo = UE.GameObject('NarutoText') -- (the name the translation layer leaves alone)
            lgo.layer = entry.layer
            lgo.transform:SetParent(b.transform, false)
            lgo.transform.localPosition = UE.Vector3(0, -ICON / 2 - 10, 0)
            local lb = lgo:AddComponent(typeof(CS.UILabel))
            if ttf ~= nil then lb.trueTypeFont = ttf elseif bmf ~= nil then lb.bitmapFont = bmf end
            lb.fontSize = 22
            pcall(function() lb.overflowMethod = CS.UILabel.Overflow.ShrinkContent end)
            lb.width = STEP - 4; lb.height = 24
            pcall(function() lb.alignment = CS.NGUIText.Alignment.Center end)
            lb.color = UE.Color(1, 1, 1, 1)
            pcall(function() lb.effectStyle = CS.UILabel.Effect.Outline; lb.effectColor = UE.Color(0.12, 0.08, 0.04, 1) end)
            lb.depth = depth + 1
            lb.text = l.name
            local col = b:AddComponent(typeof(UE.BoxCollider))
            col.size = UE.Vector3(STEP - 6, ICON + 30, 1)
            col.center = UE.Vector3(0, -12, 0)
            local btn = b:AddComponent(typeof(CS.UIButton))
            btn.tweenTarget = nil
            pcall(function() b:AddComponent(typeof(CS.UIButtonScale)) end)
            local url = l.url
            CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function()
                pcall(UE.Application.OpenURL, url)
                close()
            end))
        end
        if not pcall(function() CS.TweenScale.Begin(menu, 0.12, UE.Vector3.one) end) then menu.transform.localScale = UE.Vector3.one end
        C.closeAt = UE.Time.unscaledTime + 12
    end
    local function open(entry)
        close()
        C.entry = entry
        local links = C.links or {}
        if #links == 0 then if not C.loading then toast(word(2)) end; return end
        local ttf, bmf = fontOf(entry.transform.root)
        local depth = 300
        pcall(function() depth = entry:GetComponentInChildren(typeof(CS.UISprite), true).depth + 50 end)
        local menu = UE.GameObject('NarutoCommunityMenu')
        menu.layer = entry.layer
        menu.transform:SetParent(entry.transform.parent, false)
        menu.transform.localPosition = entry.transform.localPosition + UE.Vector3(32, 2, 0)
        menu.transform.localScale = UE.Vector3(0.6, 0.6, 1)
        C.menu = menu
        local ok, e = pcall(popup, menu.transform, entry.layer, depth, links, 'left', ttf, bmf, close)
        if not ok then pcall(UE.Debug.Log, 'NarutoCommunity box ' .. tostring(e)); return openRow(entry) end
        if not pcall(function() CS.TweenScale.Begin(menu, 0.12, UE.Vector3.one) end) then menu.transform.localScale = UE.Vector3.one end
        C.closeAt = UE.Time.unscaledTime + 12
    end
    -- The login screen's 扫码 button (UpdateFileView/…/Gird/saoma, its own Panel/ditu menu of WeChat / QQ scan): its
    -- collider is switched off, a child "NarutoSocialHit" opens the same box to its left over a full-screen catcher
    -- (a tap outside closes it, like Tencent's Mask), and its caption reads "Cộng đồng" / Community.
    local CAP = {vi = 'Cộng đồng', en = 'Community', th = 'ชุมชน', id = 'Komunitas', ms = 'Komuniti', pt = 'Comunidade', ja = 'コミュニティ', ko = '커뮤니티', zh = '社区'}
    local LG = {menu = nil}
    local function loginClose()
        if LG.menu ~= nil then pcall(function() UE.Object.Destroy(LG.menu) end) end
        LG.menu = nil
    end
    local function loginOpen(saoma)
        loginClose()
        local links = C.links or {}
        if #links == 0 then if not C.loading then toast(word(2)) end; return end
        local ttf, bmf = fontOf(saoma.transform.parent)
        local depth = 40
        local holder = UE.GameObject('NarutoSocialMenu')
        holder.layer = saoma.layer
        holder.transform:SetParent(saoma.transform, false)
        LG.menu = holder
        pcall(function()
            local m = UE.GameObject('Catch')
            m.layer = saoma.layer
            m.transform:SetParent(holder.transform, false)
            local w = m:AddComponent(typeof(CS.UIWidget))
            w.width = 4000; w.height = 4000; w.depth = depth - 1
            local c = m:AddComponent(typeof(UE.BoxCollider))
            c.size = UE.Vector3(4000, 4000, 1)
            local b = m:AddComponent(typeof(CS.UIButton))
            b.tweenTarget = nil
            CS.EventDelegate.Set(b.onClick, CS.EventDelegate.Callback(loginClose))
        end)
        local box = UE.GameObject('Box')
        box.layer = saoma.layer
        box.transform:SetParent(holder.transform, false)
        box.transform.localPosition = UE.Vector3(-30, 2, 0)
        box.transform.localScale = UE.Vector3(0.6, 0.6, 1)
        local ok, e = pcall(popup, box.transform, saoma.layer, depth, links, 'right', ttf, bmf, loginClose)
        if not ok then pcall(UE.Debug.Log, 'NarutoCommunity login box ' .. tostring(e)) end
        if not pcall(function() CS.TweenScale.Begin(box, 0.12, UE.Vector3.one) end) then box.transform.localScale = UE.Vector3.one end
    end
    local function loginHook(saoma)
        pcall(function() -- (the caption is a text-sprite label (textsprites LoginAtlas/saoma 扫码): its own wording)
            local want = CAP[M.tc] or CAP.en
            local e = M.tsp and M.tsp['LoginAtlas/saoma']
            if e ~= nil then e.tr = want end
            local cap = saoma.transform:Find('erweima/NarutoText')
            local lb = cap and cap:GetComponent(typeof(CS.UILabel))
            if lb ~= nil and lb.text ~= want then lb.text = want end
        end)
        if saoma.transform:Find('NarutoSocialHit') ~= nil then return end
        local own = saoma:GetComponent(typeof(UE.BoxCollider))
        local size = own and own.size or UE.Vector3(60, 70, 1)
        local center = own and own.center or UE.Vector3.zero
        if own ~= nil then own.enabled = false end
        pcall(function() local p = saoma.transform:Find('Panel'); if p ~= nil then p.gameObject:SetActive(false) end end)
        local hit = UE.GameObject('NarutoSocialHit')
        hit.layer = saoma.layer
        hit.transform:SetParent(saoma.transform, false)
        hit.transform.localPosition = center
        local w = hit:AddComponent(typeof(CS.UIWidget))
        w.width = math.floor(size.x); w.height = math.floor(size.y); w.depth = 20
        local col = hit:AddComponent(typeof(UE.BoxCollider))
        col.size = size
        local btn = hit:AddComponent(typeof(CS.UIButton))
        btn.tweenTarget = nil
        pcall(function() local s = hit:AddComponent(typeof(CS.UIButtonScale)); s.tweenTarget = saoma.transform:Find('erweima') end)
        CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function()
            if LG.menu ~= nil then return loginClose() end
            if C.links ~= nil then loginOpen(saoma); fetch(nil)
            else fetch(function() if C.links and #C.links > 0 then loginOpen(saoma) else toast(word(2)) end end) end
        end))
        fetch(nil)
    end
    local function hook(entry)
        if entry.transform:Find('NarutoCommunityHit') ~= nil then return end
        pcall(function() -- (the caption under the house, in the lobby font like the entries' names)
            local box = entry.transform:Find('ScaleContainer') or entry.transform
            local icon = box:Find('icon')
            local ttf, bmf = fontOf(entry.transform.root)
            local g = UE.GameObject('NarutoText')
            g.layer = entry.layer
            g.transform:SetParent(box, false)
            local ip = icon and icon.localPosition or UE.Vector3.zero
            g.transform.localPosition = UE.Vector3(ip.x, ip.y - 30, 0)
            local lb = g:AddComponent(typeof(CS.UILabel))
            if ttf ~= nil then lb.trueTypeFont = ttf elseif bmf ~= nil then lb.bitmapFont = bmf end
            lb.fontSize = 18
            pcall(function() lb.overflowMethod = CS.UILabel.Overflow.ShrinkContent end)
            lb.width = 70; lb.height = 22
            pcall(function() lb.alignment = CS.NGUIText.Alignment.Center end)
            lb.color = UE.Color(1, 1, 1, 1)
            pcall(function() lb.effectStyle = CS.UILabel.Effect.Outline; lb.effectColor = UE.Color(0.12, 0.08, 0.04, 1) end)
            pcall(function() lb.depth = icon:GetComponent(typeof(CS.UISprite)).depth + 2 end)
            lb.text = MORE[M.tc] or MORE.en
        end)
        local own = entry:GetComponent(typeof(UE.BoxCollider))
        local size = own and own.size or UE.Vector3(60, 60, 1)
        local center = own and own.center or UE.Vector3.zero
        if own ~= nil then own.enabled = false end
        local hit = UE.GameObject('NarutoCommunityHit')
        hit.layer = entry.layer
        hit.transform:SetParent(entry.transform, false)
        local col = hit:AddComponent(typeof(UE.BoxCollider))
        col.size = size; col.center = center
        pcall(function() -- (a widget gives the collider a raycast depth over the lobby's own)
            local w = hit:AddComponent(typeof(CS.UIWidget))
            w.width = math.floor(size.x); w.height = math.floor(size.y)
            w.depth = entry:GetComponentInChildren(typeof(CS.UISprite), true).depth + 1
            hit.transform.localPosition = center
            col.center = UE.Vector3.zero
        end)
        local btn = hit:AddComponent(typeof(CS.UIButton))
        btn.tweenTarget = nil
        pcall(function()
            local s = hit:AddComponent(typeof(CS.UIButtonScale))
            s.tweenTarget = entry.transform:Find('ScaleContainer')
        end)
        CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function()
            if C.menu ~= nil then return close() end
            if C.links ~= nil then open(entry); fetch(nil)
            else fetch(function() if C.links and #C.links > 0 then open(entry) else toast(word(2)) end end) end
        end))
        fetch(nil)
    end
    -- set1121: the first enabled link of an icon kind (facebook / discord) for the settings panel; after(url) or toast.
    M.communityLink = function(kind, after)
        local function pick()
            for _, l in ipairs(C.links or {}) do if l.icon == kind then return l.url end end
        end
        local u = pick()
        if u ~= nil then fetch(nil); return after(u) end
        if C.links ~= nil and not C.loading then fetch(nil) end
        -- (art1209b: no "loading" note)
        fetch(function() local x = pick(); if x ~= nil then after(x) else toast(word(2)) end end)
    end
    M.communityPrefetch = function() if C.links == nil then fetch(nil) end end -- (sup1204: the login screen asks early)
    local function inside(go)
        local t = go and go.transform
        while t ~= nil do
            if (C.menu ~= nil and t == C.menu.transform) or (C.entry ~= nil and t == C.entry.transform) then return true end
            t = t.parent
        end
        return false
    end
    local outsideAt = nil
    local tick0, nextLook = M.tick, 0
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if C.menu ~= nil then
            pcall(function()
                if outsideAt ~= nil and UE.Time.frameCount > outsideAt then
                    outsideAt = nil
                    local go = nil
                    pcall(function() go = CS.UICamera.selectedObject end)
                    if go == nil then pcall(function() go = CS.UICamera.hoveredObject end) end
                    if not inside(go) then close() end
                elseif UE.Input.GetMouseButtonDown(0) then
                    outsideAt = UE.Time.frameCount
                end
            end)
        else
            outsideAt = nil
        end
        if now >= nextLook then
            nextLook = now + 1
            local ok, e = pcall(function()
                local entry = UE.GameObject.Find('ElementEntry_weishequ')
                if entry ~= nil then hook(entry) end
                -- (user 09/12: "khi cập nhật cũng cho hiện mạng xã hội": the download screen keeps 扫码 hidden; it is shown
                -- there too and the column laid out again)
                local gird = UE.GameObject.Find('UI Root/UpdateFileView/Center/LoginAnim(Clone)/zz/rt/Gird')
                local st = gird and gird.transform:Find('saoma')
                if st ~= nil then
                    if not st.gameObject.activeSelf then
                        st.gameObject:SetActive(true)
                        pcall(function() gird:GetComponent(typeof(CS.UIGrid)):Reposition() end)
                    end
                    loginHook(st.gameObject)
                end
                -- (mute1212, user 12/12: "android và ios thiếu nút tắt tiếng": the boot screen shows the 静音 switch
                -- (Gird/SoundSwitch, KH.UISwitch), the download screen then hides it; it stays shown there, above 公告)
                local snd = gird and gird.transform:Find('SoundSwitch')
                if snd ~= nil and not snd.gameObject.activeSelf then
                    snd.gameObject:SetActive(true)
                    pcall(function() gird:GetComponent(typeof(CS.UIGrid)):Reposition() end)
                end
                if C.menu ~= nil then
                    local okLive, live = pcall(function() return C.menu.activeInHierarchy end)
                    live = okLive and live
                    local top = CS.KH.KHUIManager.LuaGetInstance():GetTopWindow()
                    if not live or now >= C.closeAt or (top ~= nil and top.name ~= 'MainUI') then close() end
                end
            end)
            if not ok then pcall(UE.Debug.Log, 'NarutoCommunity ' .. tostring(e)) end
        end
        return tick0(...)
    end
end

-- set1121 (user 21/11, via the NRT sheet session): Settings > 功能入口 "game related" grid (UISettingMoreView.grid,
-- UI Root/SettingMoreView/…/BaseSetting/…/BtnScrollView/Grid, 2 rows of 154 x 105 cells, paged by fanye arrows).
-- Hidden: 成长守护 (SpriterWebsiteShouHu), 数据查询 (SpriterWebsiteZhiJi), 礼包兑换 (SpriterWebsite6, GiftObj),
-- 超核玩家 (SpriterWebsitePremiumPlayer), 心悦会员 (SpriterWebsite16), 转设备 (SpriterWebsiteTransferPlatform); the
-- rest is packed again column by column (6 cells: one page, the arrows hidden). 口令兑换 (SpriterSecretOrder) is named
-- "Nhận Giftcode"; 客服专区 (SpriterWebsiteKefu) opens the community Fanpage link and 游戏论坛 (SpriterWebsite1) the
-- Discord link (web admin "Link cộng đồng", M.communityLink): their own collider is switched off and a child
-- "NarutoSetLink" (BoxCollider + UIWidget + UIButton) takes the tap. Re-applied whenever the game shows a hidden cell again.
do
    local HIDE = {SpriterWebsiteShouHu = true, SpriterWebsiteZhiJi = true, SpriterWebsite6 = true,
        SpriterWebsitePremiumPlayer = true, SpriterWebsite16 = true, SpriterWebsiteTransferPlatform = true}
    local LINK = {SpriterWebsiteKefu = 'facebook', SpriterWebsite1 = 'discord'}
    local GIFT = {vi = 'Nhận Giftcode', en = 'Giftcode', th = 'รับ Giftcode', id = 'Klaim Giftcode', ms = 'Tebus Giftcode',
        pt = 'Resgatar Giftcode', ja = 'ギフトコード', ko = '기프트코드', zh = '领取礼包码'}
    local view, nextFind, packed, warned = nil, 0, 99, false
    local linkGrid = nil -- links1203
    local function linkCell(c, kind)
        if c:Find('NarutoSetLink') ~= nil then return end
        local col = c:GetComponent(typeof(UE.BoxCollider))
        if col == nil then return end
        col.enabled = false
        local g = UE.GameObject('NarutoSetLink')
        g.layer = c.gameObject.layer
        g.transform:SetParent(c, false)
        local w = g:AddComponent(typeof(CS.UIWidget))
        pcall(function()
            local d = 0
            local ws = c:GetComponentsInChildren(typeof(CS.UIWidget), true)
            for k = 0, ws.Length - 1 do if ws[k].depth > d then d = ws[k].depth end end
            w.depth = d + 1
        end)
        local box = g:AddComponent(typeof(UE.BoxCollider))
        box.size = col.size; box.center = col.center
        local btn = g:AddComponent(typeof(CS.UIButton))
        btn.tweenTarget = nil
        pcall(function() local bs = g:AddComponent(typeof(CS.UIButtonScale)); bs.tweenTarget = c end)
        CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function()
            if kind == 'gift' then if M.giftOpen ~= nil then M.giftOpen() end; return end -- gift1128
            if M.communityLink ~= nil then M.communityLink(kind, function(u) pcall(UE.Application.OpenURL, u) end) end
        end))
    end
    -- set1216: opened from the Profile panel the game's UIGrid lays the cells out again after apply (cells left-aligned):
    -- the centred positions are put back whenever a visible cell is off its place
    local function place(tr)
        local n = 0
        for i = 0, tr.childCount - 1 do
            local c = tr:GetChild(i)
            if c.gameObject.activeSelf and not HIDE[c.name] then n = n + 1 end
        end
        local shift = math.max(0, (4 - math.ceil(n / 2)) * 154 / 2) -- (centred in the 4-column window)
        local k = 0
        for i = 0, tr.childCount - 1 do
            local c = tr:GetChild(i)
            if c.gameObject.activeSelf and not HIDE[c.name] then
                local x, y = shift + math.floor(k / 2) * 154, -(k % 2) * 105
                local p = c.localPosition
                if math.abs(p.x - x) > 0.5 or math.abs(p.y - y) > 0.5 then c.localPosition = UE.Vector3(x, y, 0) end
                k = k + 1
            end
        end
    end
    local function apply(v)
        local tr = v.grid.transform
        local dirty = false
        for i = 0, tr.childCount - 1 do
            local c = tr:GetChild(i)
            if HIDE[c.name] and c.gameObject.activeSelf then dirty = true end
            if (LINK[c.name] or c.name == 'SpriterSecretOrder') and c:Find('NarutoSetLink') == nil then dirty = true end
        end
        if not dirty then
            -- (set1213: the game writes 口令兑换's caption again after the panel opens: the gift wording is kept)
            pcall(function()
                local c = tr:Find('SpriterSecretOrder')
                local lb = c and c.gameObject.activeSelf and c:GetComponentInChildren(typeof(CS.UILabel), true)
                local want = GIFT[M.tc] or GIFT.en
                if lb and lb.text ~= want then lb.text = want end
            end)
            pcall(place, tr)
            if packed <= 8 and v.fanyeRight ~= nil then
                local f = v.fanyeRight.transform.parent.gameObject -- ("fanye", the two arrows; the game turns them on again)
                if f.activeSelf then f:SetActive(false) end
            end
            return
        end
        local n = 0
        for i = 0, tr.childCount - 1 do
            local c = tr:GetChild(i)
            if c.gameObject.activeSelf and not HIDE[c.name] then n = n + 1 end
        end
        local shift = math.max(0, (4 - math.ceil(n / 2)) * 154 / 2) -- (centred in the 4-column window)
        local k = 0
        for i = 0, tr.childCount - 1 do
            local c = tr:GetChild(i)
            if HIDE[c.name] then c.gameObject:SetActive(false) end
            if c.gameObject.activeSelf then
                c.localPosition = UE.Vector3(shift + math.floor(k / 2) * 154, -(k % 2) * 105, 0)
                k = k + 1
                if LINK[c.name] then pcall(linkCell, c, LINK[c.name]) end
                if c.name == 'SpriterSecretOrder' then
                    pcall(function()
                        local lb = c:GetComponentInChildren(typeof(CS.UILabel), true)
                        if lb.gameObject.name ~= 'NarutoText' then lb.gameObject.name = 'NarutoText' end
                        lb.text = GIFT[M.tc] or GIFT.en
                    end)
                    pcall(linkCell, c, 'gift') -- gift1128: our code box (M.giftOpen) instead of Tencent's SecretOrder plugin
                end
            end
        end
        packed = k
        if k <= 8 then
            pcall(function() v.fanyeRight.transform.parent.gameObject:SetActive(false) end)
        end
    end
    local tickS = M.tick
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        pcall(function()
            if view ~= nil then
                local live = false
                pcall(function() live = view.grid.gameObject.activeInHierarchy end)
                if live then
                    -- links1203 (user 03/12 "ẩn luôn phần này"): the Tencent legal links under the settings buttons
                    -- (BaseSetting/…/LinkGrid: 许可及服务协议, 隐私保护指引, 儿童隐私, 第三方共享, 隐私设置, 注销账号, 版权, 已收集信息)
                    if linkGrid == nil then
                        pcall(function()
                            local ts = view.transform:GetComponentsInChildren(typeof(UE.Transform), true)
                            for k = 0, ts.Length - 1 do if ts[k].name == 'LinkGrid' then linkGrid = ts[k].gameObject; break end end
                        end)
                    end
                    pcall(function() if linkGrid.activeSelf then linkGrid:SetActive(false) end end)
                    local ok, e = pcall(apply, view)
                    if not ok and not warned then warned = true; pcall(UE.Debug.Log, 'NarutoSet1121 ' .. tostring(e)) end
                    return
                end
                local alive = pcall(function() return view.gameObject.name end)
                if not alive then view = nil; linkGrid = nil; return end
                -- (set1213, user 13/12: the release APK showed the stock panel again: the window was built anew (relogin /
                -- back to the lobby) while the old, hidden copy still exists; with 设置 on top the view is looked up again)
                -- set1216 (user 16/12: Settings opened from the Profile panel showed the stock grid): any live copy, not only the top window
                if now >= nextFind then
                    nextFind = now + 1
                    local v = UE.Object.FindObjectOfType(typeof(CS.UISettingMoreView))
                    if v ~= nil and v ~= view then view = nil; linkGrid = nil end
                end
                return
            end
            if now < nextFind then return end
            nextFind = now + 1
            -- set1216: opened from the Profile panel (个人信息 > 设置) the settings window is not GetTopWindow(); FindObjectOfType
            -- only returns an active copy, so this costs one lookup a second while no settings window is open
            view = UE.Object.FindObjectOfType(typeof(CS.UISettingMoreView))
        end)
        return tickS(...)
    end
end

-- giftui1128 (user 28/11: "khi bấm nhận nên hiện popup hoặc dialog ... đẹp đẹp"): Settings > Nhận Giftcode opens a small
-- dialog drawn from the settings window's own art (its big frame + blue title strip, the grey field, the orange buttons,
-- the close cross, its fonts): title, a line of help, a code field (NGUI UIInput: the system keyboard types into it), Cancel /
-- Redeem. The code is posted to POST /local-game/giftcode (bearer session); the server checks it against the web admin's
-- gift codes and the reward arrives as a mail. The reply's code is worded here in the player's language; the dialog closes
-- on success and stays open (field kept) on a mistake. Without the settings window (or if building fails) the plain system
-- keyboard of gift1128 is the fallback.
do
    local G = {
        vi = {title = 'Nhận Giftcode', help = 'Nhập giftcode để nhận quà qua thư', hint = 'Nhập giftcode', cancel = 'Hủy', redeem = 'Đổi mã',
            sending = 'Đang đổi mã...', ok = 'Đổi mã thành công! Quà đã được gửi vào thư.',
            not_found = 'Giftcode không đúng, hãy kiểm tra lại.', disabled = 'Mã đã bị tắt.', not_started = 'Mã chưa đến thời gian sử dụng.',
            expired = 'Mã đã hết hạn.', wrong_server = 'Mã không dùng được ở máy chủ này.', used_up = 'Mã đã được nhận đủ số lượng.',
            already = 'Bạn đã nhận quà của mã này rồi.', no_role = 'Chưa có nhân vật.', busy = 'Thử quá nhiều lần, hãy đợi ít phút.',
            unavailable = 'Chưa đổi được mã, hãy thử lại sau.', empty = 'Hãy nhập giftcode.'},
        en = {title = 'Gift Code', help = 'Enter a gift code to get rewards by mail', hint = 'Enter gift code', cancel = 'Cancel', redeem = 'Redeem',
            sending = 'Redeeming...', ok = 'Code redeemed! Your reward has been sent to your mail.',
            not_found = 'Invalid gift code, please check it.', disabled = 'This code has been disabled.', not_started = 'This code is not active yet.',
            expired = 'This code has expired.', wrong_server = 'This code cannot be used on this server.', used_up = 'This code has been fully claimed.',
            already = 'You have already claimed this reward.', no_role = 'No character yet.', busy = 'Too many attempts, please wait a few minutes.',
            unavailable = 'Could not redeem the code, please try again later.', empty = 'Please enter a gift code.'},
        th = {title = 'กิฟต์โค้ด', help = 'กรอกกิฟต์โค้ดเพื่อรับรางวัลทางจดหมาย', hint = 'กรอกกิฟต์โค้ด', cancel = 'ยกเลิก', redeem = 'แลกโค้ด',
            sending = 'กำลังแลกโค้ด...', ok = 'แลกโค้ดสำเร็จ! ส่งรางวัลไปที่จดหมายแล้ว',
            not_found = 'กิฟต์โค้ดไม่ถูกต้อง โปรดตรวจสอบอีกครั้ง', disabled = 'โค้ดนี้ถูกปิดใช้งาน', not_started = 'โค้ดนี้ยังไม่ถึงเวลาใช้งาน',
            expired = 'โค้ดนี้หมดอายุแล้ว', wrong_server = 'ใช้โค้ดนี้ในเซิร์ฟเวอร์นี้ไม่ได้', used_up = 'โค้ดนี้ถูกรับครบจำนวนแล้ว',
            already = 'คุณรับรางวัลของโค้ดนี้ไปแล้ว', no_role = 'ยังไม่มีตัวละคร', busy = 'ลองบ่อยเกินไป โปรดรอสักครู่',
            unavailable = 'แลกโค้ดไม่สำเร็จ โปรดลองใหม่ภายหลัง', empty = 'โปรดกรอกกิฟต์โค้ด'},
        id = {title = 'Kode Hadiah', help = 'Masukkan kode hadiah untuk dapat hadiah lewat surat', hint = 'Masukkan kode hadiah', cancel = 'Batal', redeem = 'Tukar',
            sending = 'Menukar kode...', ok = 'Kode berhasil ditukar! Hadiah dikirim ke surat.',
            not_found = 'Kode hadiah salah, periksa lagi.', disabled = 'Kode ini dinonaktifkan.', not_started = 'Kode ini belum bisa digunakan.',
            expired = 'Kode ini sudah kedaluwarsa.', wrong_server = 'Kode ini tidak berlaku di server ini.', used_up = 'Kode ini sudah diklaim sampai habis.',
            already = 'Kamu sudah mengklaim hadiah kode ini.', no_role = 'Belum punya karakter.', busy = 'Terlalu banyak percobaan, tunggu beberapa menit.',
            unavailable = 'Gagal menukar kode, coba lagi nanti.', empty = 'Masukkan kode hadiah dulu.'},
        ms = {title = 'Kod Hadiah', help = 'Masukkan kod hadiah untuk dapat ganjaran melalui mel', hint = 'Masukkan kod hadiah', cancel = 'Batal', redeem = 'Tebus',
            sending = 'Menebus kod...', ok = 'Kod berjaya ditebus! Hadiah dihantar ke mel.',
            not_found = 'Kod hadiah salah, sila semak semula.', disabled = 'Kod ini telah dinyahaktifkan.', not_started = 'Kod ini belum boleh digunakan.',
            expired = 'Kod ini telah tamat tempoh.', wrong_server = 'Kod ini tidak boleh digunakan di pelayan ini.', used_up = 'Kod ini telah dituntut sepenuhnya.',
            already = 'Anda sudah menuntut hadiah kod ini.', no_role = 'Belum ada watak.', busy = 'Terlalu banyak cubaan, sila tunggu beberapa minit.',
            unavailable = 'Gagal menebus kod, sila cuba lagi nanti.', empty = 'Sila masukkan kod hadiah.'},
        pt = {title = 'Código de Presente', help = 'Digite um código para receber recompensas por correio', hint = 'Digite o código', cancel = 'Cancelar', redeem = 'Resgatar',
            sending = 'Resgatando...', ok = 'Código resgatado! A recompensa foi enviada ao correio.',
            not_found = 'Código inválido, verifique e tente de novo.', disabled = 'Este código foi desativado.', not_started = 'Este código ainda não está ativo.',
            expired = 'Este código expirou.', wrong_server = 'Este código não vale neste servidor.', used_up = 'Este código já foi totalmente resgatado.',
            already = 'Você já resgatou esta recompensa.', no_role = 'Ainda sem personagem.', busy = 'Muitas tentativas, aguarde alguns minutos.',
            unavailable = 'Não foi possível resgatar, tente mais tarde.', empty = 'Digite um código.'},
        ja = {title = 'ギフトコード', help = 'ギフトコードを入力すると報酬がメールで届きます', hint = 'ギフトコードを入力', cancel = 'キャンセル', redeem = '交換',
            sending = '交換中...', ok = '交換しました！報酬はメールで送られました。',
            not_found = 'ギフトコードが正しくありません。ご確認ください。', disabled = 'このコードは無効です。', not_started = 'このコードはまだ使えません。',
            expired = 'このコードは期限切れです。', wrong_server = 'このサーバーでは使えないコードです。', used_up = 'このコードは上限数まで受け取られました。',
            already = 'この報酬は受け取り済みです。', no_role = 'キャラクターがいません。', busy = '試行回数が多すぎます。数分後に再試行してください。',
            unavailable = '交換できませんでした。後でもう一度お試しください。', empty = 'ギフトコードを入力してください。'},
        ko = {title = '기프트코드', help = '기프트코드를 입력하면 보상이 우편으로 발송됩니다', hint = '기프트코드 입력', cancel = '취소', redeem = '교환',
            sending = '교환 중...', ok = '교환 완료! 보상이 우편으로 발송되었습니다.',
            not_found = '잘못된 기프트코드입니다. 다시 확인하세요.', disabled = '비활성화된 코드입니다.', not_started = '아직 사용할 수 없는 코드입니다.',
            expired = '기간이 만료된 코드입니다.', wrong_server = '이 서버에서 사용할 수 없는 코드입니다.', used_up = '이 코드는 수령 가능 수량이 모두 소진되었습니다.',
            already = '이미 받은 보상입니다.', no_role = '캐릭터가 없습니다.', busy = '시도 횟수가 너무 많습니다. 잠시 후 다시 시도하세요.',
            unavailable = '교환하지 못했습니다. 잠시 후 다시 시도하세요.', empty = '기프트코드를 입력하세요.'},
        zh = {title = '礼包码兑换', help = '输入礼包码，奖励将通过邮件发放', hint = '输入礼包码', cancel = '取消', redeem = '兑换',
            sending = '兑换中...', ok = '兑换成功！奖励已通过邮件发放。',
            not_found = '礼包码错误，请检查后重试', disabled = '礼包码已停用', not_started = '礼包码尚未到使用时间',
            expired = '礼包码已过期', wrong_server = '该礼包码不能在本服使用', used_up = '礼包码已被领完',
            already = '你已领取过该礼包', no_role = '尚未创建角色', busy = '尝试次数过多，请稍后再试',
            unavailable = '兑换失败，请稍后再试', empty = '请输入礼包码'},
    }
    local function t(key) local L = G[M.tc] or G.en; return L[key] or G.en[key] or key end
    local function toast(s) pcall(function() CS.KH.UIAPI.ShowMsgTip(s) end) end
    local function log(s) pcall(UE.Debug.Log, 'NarutoGift ' .. tostring(s)) end
    local KB, busy, kb, box = UE.TouchScreenKeyboard, false, nil, nil
    local function close()
        local b = box; box = nil; M.giftTint = nil
        if b ~= nil then pcall(function() UE.Object.Destroy(b.go) end) end
    end
    -- giftmsg1128 (user 28/11: "giftcode sai thì ghi cho người ta biết"): the outcome is written in the dialog itself, on a
    -- line under the field (red for a refusal, grey while sending) and stays until the code is edited; without the dialog
    -- (keyboard fallback) it is a toast. Success: a toast and the dialog closes.
    local function say(key)
        local okS = box ~= nil and pcall(function()
            local lb = box.status
            lb.text = t(key)
            lb.color = key == 'sending' and UE.Color(0.45, 0.36, 0.25, 1) or UE.Color(0.80, 0.12, 0.06, 1)
            if box.edge ~= nil then box.edge.color = key == 'sending' and box.edgeColor or UE.Color(0.80, 0.16, 0.08, 1) end
            box.shown = box.input.value
        end)
        if not okS then toast(t(key)) end
    end
    local function send(raw)
        if busy then return end
        local code = string.upper((string.gsub(raw or '', '[%s%-_]', '')))
        if code == '' then say('empty'); return end
        if not string.match(code, '^%w+$') or #code > 40 then say('not_found'); return end
        local token = (NARUTO_LOCAL_LOGIN or {}).sessionToken
        if NARUTO_SERVER_URL == nil or token == nil then say('unavailable'); return end
        busy = true
        say('sending')
        local ok, e = pcall(function()
            local r = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. '/local-game/giftcode', 'POST')
            r.uploadHandler = UE.Networking.UploadHandlerRaw(CS.System.Text.Encoding.UTF8:GetBytes('{"code":"' .. code .. '"}'))
            r.downloadHandler = UE.Networking.DownloadHandlerBuffer()
            r:SetRequestHeader('Content-Type', 'application/json')
            r:SetRequestHeader('Authorization', 'Bearer ' .. tostring(token))
            r.timeout = 25
            r:SendWebRequest():completed('+', function(_)
                busy = false
                local okR, er = pcall(function()
                    if r.responseCode ~= 200 then say('unavailable'); return end
                    local d = CS.MiniJSON.Json.Deserialize(r.downloadHandler.text)
                    local key = (d ~= nil and d:ContainsKey('code')) and tostring(d:get_Item('code')) or 'unavailable'
                    if G.en[key] == nil then key = 'unavailable' end
                    if key == 'ok' then toast(t('ok')); close() else say(key) end
                end)
                if not okR then say('unavailable'); log(er) end
                pcall(function() r:Dispose() end)
            end)
        end)
        if not ok then busy = false; say('unavailable'); log(e) end
    end

    -- the settings window's own pieces: a sprite of that name (its atlas) and a label of that style (its font)
    local function spriteNamed(root, name)
        local ss = root:GetComponentsInChildren(typeof(CS.UISprite), true)
        for i = 0, ss.Length - 1 do if ss[i].spriteName == name and ss[i].atlas ~= nil then return ss[i] end end
    end
    local function build(root)
        local frameSp, stripSp = spriteNamed(root, 'icon-tongyong-datankuang'), spriteNamed(root, 'tongyong-diwen')
        local btnSp = spriteNamed(root, 'bth-tongyong-000')
        local crossSp, dimSp = spriteNamed(root, 'icon-tongyong-cha'), spriteNamed(root, 'SceneFadeInOutSprite')
        if not (frameSp and stripSp and btnSp and crossSp and dimSp) then return nil end
        local btnLb = btnSp.transform:GetComponentInChildren(typeof(CS.UILabel), true)
        local layer = root.gameObject.layer
        local go = UE.GameObject('NarutoGiftBox')
        go.layer = layer
        go.transform:SetParent(root, false)
        local panel = go:AddComponent(typeof(CS.UIPanel))
        panel.depth = 460
        local function node(name, parent, x, y)
            local g = UE.GameObject(name)
            g.layer = layer
            g.transform:SetParent(parent or go.transform, false)
            g.transform.localPosition = UE.Vector3(x or 0, y or 0, 0)
            return g
        end
        local function sprite(g, src, w, h, depth, sliced)
            local sp = g:AddComponent(typeof(CS.UISprite))
            sp.atlas = src.atlas; sp.spriteName = src.spriteName
            if sliced then pcall(function() sp.type = CS.UISprite.Type.Sliced end) end
            sp.width = w; sp.height = h; sp.depth = depth
            return sp
        end
        local function label(g, size, w, h, depth, color, outline)
            local lb = g:AddComponent(typeof(CS.UILabel))
            if btnLb ~= nil then
                if btnLb.trueTypeFont ~= nil then lb.trueTypeFont = btnLb.trueTypeFont else lb.bitmapFont = btnLb.bitmapFont end
            end
            lb.fontSize = size
            pcall(function() lb.overflowMethod = CS.UILabel.Overflow.ShrinkContent end)
            lb.width = w; lb.height = h; lb.depth = depth
            pcall(function() lb.alignment = CS.NGUIText.Alignment.Center end)
            lb.color = color
            pcall(function() lb.applyGradient = false end)
            if outline ~= nil then pcall(function() lb.effectStyle = CS.UILabel.Effect.Outline; lb.effectColor = outline end) end
            return lb
        end
        local function button(g, w, h, depth, fn)
            local col = g:AddComponent(typeof(UE.BoxCollider))
            col.size = UE.Vector3(w, h, 1)
            local wd = g:GetComponent(typeof(CS.UIWidget))
            if wd == nil then wd = g:AddComponent(typeof(CS.UIWidget)); wd.width = w; wd.height = h; wd.depth = depth end
            local btn = g:AddComponent(typeof(CS.UIButton))
            btn.tweenTarget = nil
            pcall(function() g:AddComponent(typeof(CS.UIButtonScale)) end)
            CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(fn))
        end
        local W, H = 600, 346
        -- dimmed screen: swallows taps behind the dialog
        local dim = node('Dim')
        local dsp = sprite(dim, dimSp, 2600, 1600, 0, true)
        dsp.color = UE.Color(0, 0, 0, 0.92)
        local dcol = dim:AddComponent(typeof(UE.BoxCollider)); dcol.size = UE.Vector3(2600, 1600, 1)
        local body = node('Body')
        sprite(node('Frame', body.transform), frameSp, W, H, 2, false)
        sprite(node('Strip', body.transform, 0, 145), stripSp, W - 16, 48, 3, false)
        local title = label(node('NarutoText', body.transform, 0, 146), 30, W - 160, 40, 6, UE.Color(1, 0.97, 0.86, 1), UE.Color(0.10, 0.18, 0.32, 1))
        title.text = t('title')
        local help = label(node('NarutoText', body.transform, 0, 74), 22, W - 90, 30, 6, UE.Color(0.42, 0.27, 0.13, 1), nil)
        help.text = t('help')
        -- the code field
        local field = node('Field', body.transform, 0, 14)
        local fsp = sprite(field, dimSp, W - 160, 60, 4, true)
        fsp.color = UE.Color(0.20, 0.12, 0.04, 0.85)
        local edge = sprite(node('Edge', field.transform), dimSp, W - 156, 64, 3, true)
        edge.color = UE.Color(0.55, 0.38, 0.16, 1)
        local text = label(node('NarutoText', field.transform), 30, W - 180, 40, 6, UE.Color(1, 1, 1, 1), nil)
        text.text = ''
        local fcol = field:AddComponent(typeof(UE.BoxCollider)); fcol.size = UE.Vector3(W - 160, 60, 1)
        local inp = field:AddComponent(typeof(CS.UIInput))
        inp.label = text
        pcall(function() inp.defaultText = t('hint') end)
        pcall(function() inp.defaultColor = UE.Color(0.80, 0.74, 0.64, 0.8) end)
        pcall(function() inp.activeTextColor = UE.Color(1, 1, 1, 1) end)
        pcall(function() inp.characterLimit = 40 end)
        pcall(function() inp.keyboardType = CS.UIInput.KeyboardType.ASCIICapable end)
        pcall(function() inp.validation = CS.UIInput.Validation.Alphanumeric end)
        pcall(function() inp.onReturnKey = CS.UIInput.OnReturnKey.Submit end)
        pcall(function() inp.value = '' end)
        -- donekey1213 (user: "giftcode trong game bấm xong nên bấm đổi mã thay vì bấm xong nó tự duyệt"): the keyboard's
        -- Done only closes the keyboard and keeps the code in the field; only the Redeem button sends it (send() ignores
        -- a second tap while the first is on its way).
        CS.EventDelegate.Set(inp.onSubmit, CS.EventDelegate.Callback(function() end))
        -- (NGUI keeps the hint's grey on a typed code once the field loses focus: the code is drawn white)
        local white, grey = UE.Color(1, 1, 1, 1), UE.Color(0.80, 0.74, 0.64, 0.8)
        -- the outcome line under the field (say()); cleared once the code is edited
        local status = label(node('NarutoText', body.transform, 0, -44), 22, W - 80, 28, 6, UE.Color(0.80, 0.12, 0.06, 1), nil)
        status.text = ''
        local function tint()
            pcall(function() text.color = (inp.value ~= nil and inp.value ~= '') and white or grey end)
            pcall(function()
                if box ~= nil and box.shown ~= nil and inp.value ~= box.shown and not busy then
                    box.shown = nil; status.text = ''; edge.color = box.edgeColor
                end
            end)
        end
        pcall(function() CS.EventDelegate.Add(inp.onChange, CS.EventDelegate.Callback(tint)) end)
        M.giftTint = tint
        -- the buttons
        local function orange(name, x, key, fn)
            local b = node(name, body.transform, x, -104)
            local inner = node('Sprite', b.transform)
            sprite(inner, btnSp, 210, 66, 4, false)
            local lb = label(node('NarutoText', inner.transform), 28, 180, 34, 6, UE.Color(0.32, 0.14, 0.02, 1), nil)
            lb.text = t(key)
            button(b, 210, 66, 5, fn)
            pcall(function() b:GetComponent(typeof(CS.UIButtonScale)).tweenTarget = inner.transform end)
        end
        orange('Cancel', -130, 'cancel', function() close() end)
        orange('Redeem', 130, 'redeem', function() send(inp.value) end)
        local x = node('Close', body.transform, W / 2 - 30, H / 2 - 26)
        sprite(x, crossSp, 62, 54, 8, false)
        button(x, 70, 64, 8, function() close() end)
        pcall(function() body.transform.localScale = UE.Vector3(0.85, 0.85, 1); CS.TweenScale.Begin(body, 0.12, UE.Vector3.one) end)
        return {go = go, input = inp, status = status, edge = edge, edgeColor = UE.Color(0.55, 0.38, 0.16, 1)}
    end
    M.giftOpen = function()
        -- gift1221 (user 21/12: "giftcode hình như không nhập được"): with the settings window not on top (opened over
        -- another window, or from 个人信息) the dialog was not built and the plain system keyboard was opened instead; on
        -- a device where it did not show, that keyboard handle stayed and every later tap did nothing. The dialog is now
        -- built in whichever settings window is open, and a keyboard left over is dropped.
        if box ~= nil then return end
        if kb ~= nil then
            local live = false
            pcall(function() live = kb.active and kb.status == KB.Status.Visible end)
            if live then return end
            pcall(function() kb.active = false end)
            kb = nil
        end
        pcall(function() local old = UE.GameObject.Find('NarutoGiftBox'); if old ~= nil then UE.Object.Destroy(old) end end)
        local ok, e = pcall(function()
            local root = nil
            local top = CS.KH.KHUIManager.LuaGetInstance():GetTopWindow()
            if top ~= nil and top.gameObject.name == 'SettingMoreView' then root = top.transform end
            if root == nil then
                local v = UE.Object.FindObjectOfType(typeof(CS.UISettingMoreView))
                local t = v and v.transform
                while t ~= nil and t.name ~= 'SettingMoreView' do t = t.parent end
                root = t or (v and v.transform)
            end
            if root ~= nil then box = build(root) end
        end)
        if not ok then log('box ' .. tostring(e)); close() end
        if box ~= nil then return end
        ok, e = pcall(function() -- (fallback: the plain system keyboard)
            kb = KB.Open('', UE.TouchScreenKeyboardType.ASCIICapable, false, false, false, false, t('hint'))
        end)
        if not ok then kb = nil; log('open ' .. tostring(e)) end
    end
    M.giftClose = close
    if not M.giftTick then
        M.giftTick = true
        local tickG = M.tick
        M.tick = function(...)
            if M.giftKb ~= nil then pcall(M.giftKb) end
            if M.giftTint ~= nil then pcall(M.giftTint) end
            if M.giftStale ~= nil then pcall(M.giftStale) end
            return tickG(...)
        end
    end
    -- (stale1213: the dialog lives in the settings window: closed or rebuilt with it, the handle stayed and Nhận Giftcode
    -- did nothing until the game restarted. Checked twice a second while a dialog is open.)
    local staleAt = 0
    M.giftStale = function()
        if box == nil then return end
        local now = UE.Time.unscaledTime
        if now < staleAt then return end
        staleAt = now + 0.5
        local ok, on = pcall(function() return box.go.activeInHierarchy end)
        if not (ok and on) then close() end
    end
    M.giftKb = function()
        if kb == nil then return end
        local st = kb.status
        if st == KB.Status.Done then local text = kb.text; kb = nil; send(text)
        elseif st == KB.Status.Canceled or st == KB.Status.LostFocus then kb = nil end
    end
end

-- 2026-11-22 (sheet đợt 7, act 488 幸运礼券簿): the activity page reads the bag (GetItemCount) inside the reply callback of
-- ZONE_ACT_RUN_ACT_CMD, but the APK's local-transport.lua (≤ 1080080003) runs that callback BEFORE the reply's
-- ZONE_INFO_CHANGE notices, so the page showed the count before the buy / draw (0 after buying, 1 after drawing, a buy
-- asked while holding a coupon). Hot fix through this pack: that command's callback is held and run on the next frame,
-- after the notices. state.sendBytes is looked up at each call (sendProto and local-lua-transport.lua), so a wrap is
-- enough. (hook1205: the wrap used to be made when this pack loaded, but on the device the pack loads before the
-- transport, st.sendBytes was still nil and the fix never ran. Now one wrap, made by M.sendHookInstall from the tick once
-- st.sendBytes exists, flagged in the state so pack reloads do not stack it; it calls M.sendHooks[command](body,
-- callback) -> a replacement callback, looked up at call time so a reloaded pack's hooks apply.)
M.sendHooks = M.sendHooks or {}
M.actHeld = M.actHeld or {}
function M.sendHookInstall()
    local st = NARUTO_LOCAL_LOGIN
    if st == nil or st.sendBytes == nil or st.narutoSendHook then return end
    local inner = st.sendBytes
    st.sendBytes = function(command, body, callback, onFailure)
        local h = M.sendHooks[command]
        -- resgate1218: a hook may also return a replacement body (second value)
        if h then local ok, cb, nb = pcall(h, body, callback); if ok then if cb then callback = cb end; if nb then body = nb end end end
        return inner(command, body, callback, onFailure)
    end
    st.narutoSendHook = true
end
M.sendHooks[50398851] = function(body, callback)
    if not callback then return nil end
    return function(...)
        local args = table.pack(...)
        M.actHeld[#M.actHeld + 1] = function() return callback(table.unpack(args, 1, args.n)) end
    end
end
-- (d21 r75, 07/12) 黑市商人: BlackMarketeerOperation.onBuyReturn / onSellReturn / onChangeReturn refresh the view (MainUIRefresh ->
-- SetItemInfo -> KHPropManager.GetItemCount) inside the reply callback, before the reply's notices: the owned count showed the
-- count before the trade until the next one. ZONE_BOURSE_BUY_GOODS / SELL_GOODS / DO_EXCHANGE are held like act 488.
for _, c in ipairs({50561058, 50561059, 50561064}) do M.sendHooks[c] = M.sendHooks[50398851] end
-- rtvios1213 (user: "Sửa luôn"): 实时语音 is not on iOS yet (the relay audio of rtv1212 is android.media over JNI: on iPhone
-- the rooms joined but every mic open failed, "Không mở được micro" every ~10 s). The server cannot tell iOS at login (the
-- login request carries no device), so on iPhone the ZONE_LOGIN reply's top-level 115 open_real_time_voice 1 becomes 0
-- before the game reads it: the feature is off as before rtv1212. Android unchanged.
if UE.Application.platform == UE.RuntimePlatform.IPhonePlayer then
    local function off115(b)
        if type(b) ~= 'string' then return nil end
        local i, n = 1, #b
        local function varint()
            local v, sh = 0, 0
            while i <= n do
                local c = string.byte(b, i); i = i + 1
                v = v + (c & 0x7f) * (1 << sh); sh = sh + 7
                if c < 0x80 then return v end
            end
            return nil
        end
        while i <= n do
            local at = i
            local key = varint(); if key == nil then return nil end
            local tag, wire = key >> 3, key & 7
            if wire == 0 then
                local vs = i
                local v = varint(); if v == nil then return nil end
                if tag == 115 and v ~= 0 and i == vs + 1 then return string.sub(b, 1, vs - 1) .. '\0' .. string.sub(b, i) end
            elseif wire == 2 then
                local len = varint(); if len == nil then return nil end
                i = i + len
            elseif wire == 1 then i = i + 8
            elseif wire == 5 then i = i + 4
            else return nil end
        end
        return nil
    end
    M.sendHooks[50397185] = function(body, callback)
        if not callback then return nil end
        return function(bytes, ...)
            local ok, nb = pcall(off115, bytes)
            if ok and nb then bytes = nb; pcall(UE.Debug.Log, 'NarutoRTV ios: login 115 -> 0'); pcall(function() NARUTO_IOS.log('rtvios1213 login 115 -> 0') end) end
            return callback(bytes, ...)
        end
    end
end
-- resgate1218 (người dùng 18/12: người chơi chưa cập nhật bản vá mà gặp người bản mới thì trận PvP lệch dữ liệu): ZONE_LOGIN
-- mang thêm trường 1999 = bản vá mà trình cập nhật của game ghi lại (PlayerPrefs resver_<apk>, "0.171.27.6" -> 171027006), vì
-- local-zone.lua trong APK chỉ đoán từ tên file *_cures.ifs.res (máy chưa vá lần nào gửi "?"). Server (ClientResGate,
-- <data>/client-gate.json) trả -3421 cho bản vá cũ hơn mức tối thiểu; ở đây hộp báo đó thành "Cập nhật": Android khởi động
-- lại game (GlobalUtils.restart, lúc mở game tự tải bản vá), iPhone đóng game để người chơi mở lại. zh: hộp gốc của game.
do
    local function varint(n)
        local t = {}
        repeat
            local c = n & 0x7f; n = n >> 7
            t[#t + 1] = string.char(n ~= 0 and (c | 0x80) or c)
        until n == 0
        return table.concat(t)
    end
    -- iPhone: Application.version is CFBundleShortVersionString "1.80.80" (3 numbers, see build_player_ipa.py r12), so the
    -- key the updater wrote may be resver_1.80.80 or resver_1.80.80.8: every candidate is read, the highest wins.
    local function prefsRes()
        local best, seen = nil, {}
        local keys = {}
        pcall(function() keys[#keys + 1] = 'resver_' .. UE.Application.version end)
        keys[#keys + 1] = 'resver_1.80.80.8'; keys[#keys + 1] = 'resver_1.80.80'
        for _, k in ipairs(keys) do
            if not seen[k] then
                seen[k] = true
                local ok, v = pcall(function() return UE.PlayerPrefs.GetString(k, '') end)
                local a, b, c = nil, nil, nil
                if ok and type(v) == 'string' then a, b, c = string.match(v, '^0%.(%d+)%.(%d+)%.(%d+)$') end
                local n = a and math.tointeger(tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c))
                if n and (best == nil or n > best) then best = n end
            end
        end
        return best
    end
    M.resgatePrefsRes = prefsRes
    -- ZoneLoginResp: 1 ret_info { 1 ret_code int32 } -> ret_code (nil when unreadable)
    local function retCode(bytes)
        if type(bytes) ~= 'string' then return nil end
        local i, n = 1, #bytes
        local function rv()
            local v, sh = 0, 0
            while i <= n and sh < 70 do
                local c = string.byte(bytes, i); i = i + 1
                v = v | ((c & 0x7f) << sh); sh = sh + 7
                if c < 0x80 then return v end
            end
            return nil
        end
        while i <= n do
            local key = rv(); if key == nil then return nil end
            local tag, wire = key >> 3, key & 7
            if wire == 0 then if rv() == nil then return nil end
            elseif wire == 2 then
                local len = rv(); if len == nil then return nil end
                if tag == 1 then
                    local stop = i + len
                    while i < stop do
                        local k = rv(); if k == nil then return nil end
                        if k == 8 then local v = rv(); if v and v >= 0x80000000 and v < 0x100000000 then v = v - 0x100000000 end; return v end
                        local w = k & 7
                        if w == 0 then rv() elseif w == 2 then local l = rv(); if l == nil then return nil end; i = i + l
                        elseif w == 1 then i = i + 8 elseif w == 5 then i = i + 4 else return nil end
                    end
                    return 0
                end
                i = i + len
            elseif wire == 1 then i = i + 8
            elseif wire == 5 then i = i + 4
            else return nil end
        end
        return nil
    end
    local T = {
        vi = {'Đã có bản cập nhật mới. Game sẽ khởi động lại để tải bản mới.', 'Đã có bản cập nhật mới. Game sẽ đóng lại, vui lòng mở lại game để cập nhật.'},
        en = {'A new update is available. The game will restart to download it.', 'A new update is available. The game will close, please open it again to update.'},
        zh = {'有新版本可用。游戏将重启以下载新版本。', '有新版本可用。游戏将关闭，请重新打开游戏进行更新。'},
        th = {'มีอัปเดตใหม่ เกมจะรีสตาร์ทเพื่อดาวน์โหลดเวอร์ชันใหม่', 'มีอัปเดตใหม่ เกมจะปิดลง กรุณาเปิดเกมอีกครั้งเพื่ออัปเดต'},
        id = {'Pembaruan baru tersedia. Game akan dimulai ulang untuk mengunduhnya.', 'Pembaruan baru tersedia. Game akan ditutup, silakan buka kembali untuk memperbarui.'},
        ms = {'Kemas kini baharu tersedia. Permainan akan dimulakan semula untuk memuat turunnya.', 'Kemas kini baharu tersedia. Permainan akan ditutup, sila buka semula untuk mengemas kini.'},
        pt = {'Uma nova atualização está disponível. O jogo será reiniciado para baixá-la.', 'Uma nova atualização está disponível. O jogo será fechado, abra-o novamente para atualizar.'},
        ja = {'新しいアップデートがあります。ダウンロードのためゲームを再起動します。', '新しいアップデートがあります。ゲームを終了します。もう一度起動してアップデートしてください。'},
        ko = {'새 업데이트가 있습니다. 다운로드를 위해 게임을 다시 시작합니다.', '새 업데이트가 있습니다. 게임이 종료됩니다. 다시 실행하여 업데이트하세요.'},
    }
    local function showUpdate()
        local ios = UE.Application.platform == UE.RuntimePlatform.IPhonePlayer
        local t = T[M.tc] or T.en
        local function go()
            if ios then pcall(function() UE.Application.Quit() end); return end
            -- the game's restart (as vid1205), run from the tick a moment later, not inside the dialog / login callback
            M.resgateRestartAt = UE.Time.realtimeSinceStartup + 0.3
        end
        pcall(UE.Debug.Log, 'NarutoResGate login -3421: update box')
        -- KHUtilForLua.ShowMsgOK only takes the text (no callback), so the two-button box: OK = update, Cancel = stay
        -- on the login screen (the next login asks again)
        if not pcall(function() CS.KH.KHUtilForLua.ShowMsgOKCancel(ios and t[2] or t[1], nil, go, nil, function() end) end) then go() end
    end
    M.resgateShow = showUpdate
    local prev = M.sendHooks[50397185]
    if prev ~= nil and prev == M.resgateHook then prev = M.resgatePrev end
    M.resgatePrev = prev
    M.resgateHook = function(body, callback)
        local cb = callback
        if prev then local ok, c = pcall(prev, body, callback); if ok and c then cb = c end end
        local nb = nil
        local res = prefsRes()
        if res and type(body) == 'string' then nb = body .. varint(1999 << 3) .. varint(res) end
        if M.code ~= 'zh' and cb then
            local inner = cb
            cb = function(bytes, ...)
                local ok, code = pcall(retCode, bytes)
                if ok and code == -3421 then showUpdate(); return end
                return inner(bytes, ...)
            end
        end
        return cb, nb
    end
    M.sendHooks[50397185] = M.resgateHook
end
do
    local tickA = M.tick
    M.tick = function(...)
        local held = M.actHeld
        while #held > 0 do
            local ok, e = pcall(table.remove(held, 1))
            if not ok then warn('act reply', e) end
        end
        if not (NARUTO_LOCAL_LOGIN or {}).narutoSendHook then pcall(M.sendHookInstall) end
        if M.resgateRestartAt and UE.Time.realtimeSinceStartup >= M.resgateRestartAt then
            M.resgateRestartAt = nil
            pcall(UE.Debug.Log, 'NarutoResGate restart')
            if not pcall(function() CS.KH.GlobalUtils.restart() end) then pcall(function() CS.KH.KHGlobalExt.RebootGame() end) end
        end
        return tickA(...)
    end
end
-- wait1219 (shinobi 19/12 evening: ~500 "Không nhận được phản hồi từ máy chủ" boxes in 45 min over 231 players while the
-- world answered commands in ~25 ms; 409 of 600 timed-out commands DID reach nginx and got 200, many finishing right at
-- the client's 10 s mark: the path player <-> Cloudflare <-> server, worst from Vietnam). The APK transport
-- (state.sendBytes) sets request.timeout = 10 before SendWebRequest, and a UnityWebRequest's timeout cannot change once
-- sent, so the UnityWebRequest property setter is wrapped: that 10 on a game command (/local-game/command/<id>) that is not
-- a background one becomes CMD_TIMEOUT. nginx gives the world 75 s (connect 5 s), so retry1213's 502/503/504 resend rule
-- stays safe. Marked on the shared metatable, so a pack reload wraps it once.
do
    local CMD_TIMEOUT = 25
    local BG = {}
    for _, id in ipairs({51449873, 50475392, 50597925, 50397264, 50634784, 50607234, 51384566, 50405638, 50606176, 50401591,
        51449103, 51384321, 50606853, 50397200, 50606709, 50405376, 50405377, 50405378, 51384866, 50397186, 51380232,
        51515469, 419430403, 50397985}) do BG[tostring(id)] = true end
    pcall(function()
        local probe = UE.Networking.UnityWebRequest('http://127.0.0.1/', 'GET')
        local mt = getmetatable(probe)
        pcall(function() probe:Dispose() end)
        if type(mt) ~= 'table' or rawget(mt, '__wait1219') then return end
        local set = rawget(mt, '__newindex')
        if type(set) ~= 'function' then return end
        rawset(mt, '__wait1219', true)
        local logged = 0
        rawset(mt, '__newindex', function(o, k, v)
            if k == 'timeout' and v == 10 then
                local ok, url = pcall(function() return o.url end)
                local id = ok and type(url) == 'string' and url:match('/local%-game/command/(%d+)') or nil
                if id ~= nil and not BG[id] then
                    set(o, k, CMD_TIMEOUT)
                    if logged < 3 then
                        logged = logged + 1
                        pcall(function() UE.Debug.Log('NarutoWait1219 command ' .. id .. ' timeout ' .. tostring(o.timeout)) end)
                    end
                    return
                end
            end
            return set(o, k, v)
        end)
        M.wait1219 = CMD_TIMEOUT
        pcall(UE.Debug.Log, 'NarutoWait1219 on')
    end)
end
-- replay1222 (user 22/12: "quan trọng là làm sao cho hết cái thông báo mất kết nối thật phiền phức"; shinobi: ~49 boxes a
-- minute came from the player's own link: timeouts, cut SSL, half replies). retrySend gives each foreground command an id;
-- a server that answers X-Naruto-Replay: 1 runs an id once and gives every later try the first run's reply
-- (CommandReplay.cs), so a command whose reply was lost can be sent again without a second buy or claim. The header has to
-- go in before SendWebRequest, inside the APK transport, so it is added when the transport sets request.timeout = 10, its
-- last property. Own wrap over wait1219's with its own flag (any other timeout value passes that one unchanged).
-- st.replayNow = {id, lost = earlier tries that may have reached the server, timeout, sent = header added}.
do
    pcall(function()
        local probe = UE.Networking.UnityWebRequest('http://127.0.0.1/', 'GET')
        local mt = getmetatable(probe)
        pcall(function() probe:Dispose() end)
        if type(mt) ~= 'table' or rawget(mt, '__replay1222') then return end
        local set = rawget(mt, '__newindex')
        if type(set) ~= 'function' then return end
        rawset(mt, '__replay1222', true)
        rawset(mt, '__newindex', function(o, k, v)
            local now = k == 'timeout' and v == 10 and (NARUTO_LOCAL_LOGIN or {}).replayNow or nil
            if now ~= nil and not now.sent then
                local ok = pcall(function() o:SetRequestHeader('X-Naruto-Req', now.id .. ';' .. now.lost) end)
                if ok then
                    now.sent = true
                    if now.timeout ~= nil then return set(o, k, now.timeout) end
                end
            end
            return set(o, k, v)
        end)
        pcall(UE.Debug.Log, 'NarutoReplay1222 on')
    end)
end
-- cut1224 (shinobi 24/12: ~3 "Attempted to read past the end of the stream" a minute, 167 of the 200 players with it also
-- had 6 s timeouts): when the time runs out or the link breaks while the body is still coming in, UnityWebRequest keeps
-- responseCode 200 and sets error, and the APK transport only looks at the code, so it parsed the half body and showed
-- "Game chưa xử lý được phản hồi". A game command's 200 with an error, or without X-Protobuf-Message (every 200 of the
-- server has it; a page put in by a network on the way does not), now reads as 0 = reply lost, so retrySend below fetches
-- it again under the same id. Wraps the shared metatable's getter once, as wait1219 does the setter.
do
    pcall(function()
        local probe = UE.Networking.UnityWebRequest('http://127.0.0.1/', 'GET')
        local mt = getmetatable(probe)
        pcall(function() probe:Dispose() end)
        if type(mt) ~= 'table' or rawget(mt, '__cut1224') then return end
        local get = rawget(mt, '__index')
        if type(get) ~= 'function' then return end
        rawset(mt, '__cut1224', true)
        local logged = 0
        rawset(mt, '__index', function(o, k)
            local v = get(o, k)
            if k ~= 'responseCode' or v ~= 200 then return v end
            local ok, why = pcall(function()
                local url = get(o, 'url')
                if type(url) ~= 'string' or not url:find('/local-game/command/', 1, true) then return nil end
                local e = get(o, 'error')
                if e ~= nil and e ~= '' then return tostring(e) end
                local name = get(o, 'GetResponseHeader')(o, 'X-Protobuf-Message')
                if name == nil or name == '' then return 'no message header' end
                return nil
            end)
            if not ok or why == nil then return v end
            if logged < 20 then
                logged = logged + 1
                pcall(function() UE.Debug.Log('NarutoCut1224 ' .. tostring(get(o, 'url')):match('(%d+)$') .. ' ' .. why) end)
            end
            return 0
        end)
        pcall(UE.Debug.Log, 'NarutoCut1224 on')
    end)
end
-- retry1213 (players on shinobi: "Không nhận được phản hồi từ máy chủ. Hãy thử lại." — mostly 502 while the world
-- restarted for a deploy, and refused connections). The APK transport (main.lua state.sendBytes) shows that box for any
-- reply other than 200/204/401/501. Here a request is sent again, with growing waits (about 20 s in all) before the box,
-- but ONLY when the server certainly did not run it: HTTP 502/503/504 (nginx: world not listening; the client gives up
-- after 10 s, before nginx's own read timeout, so a 504 here is a connect timeout) or 521/522/523 (Cloudflare: origin
-- unreachable), or status 0 with a connect error (refused / cannot connect / cannot resolve / unreachable). A timeout,
-- a cut-off reply or any other code is never resent (a buy or a claim could run twice) and keeps the old box. (replay1222:
-- a lost reply is resent too when the server answers X-Naruto-Replay, under the same id.)
-- backgroundCommands (main.lua's list) keep the old behaviour; push-wait is its own GET, not through here.
-- A resend keeps the first send's session token (dropped silently if the player logged in again, as main.lua does) and
-- its X-Naruto-Attempt. The box of a failure that will be resent is held by main.lua's own errorTip gate
-- (state.nextTransportTip), which is read in the same frame right after onFailure. Own wrap with its own flag, outside
-- the hook wrap, so a pack reload in a running game adds it; the policy is looked up at call time (M.retrySend).
do
    local RETRY_WAIT = {1, 2, 3, 4, 5, 5}
    local BACKGROUND = {}
    for _, id in ipairs({51449873, 50475392, 50597925, 50397264, 50634784, 50607234, 51384566, 50405638,
        50606176, 50401591, 51449103, 51384321, 50606853,
        -- s0tip1214 (players on shinobi 14/12: the box "while playing"; ~70% of the status-0 reports were these): 红点,
        -- 入口点击上报, TSS 1/2/3, PvP 延迟探测, 心跳, 房间心跳 — sent on their own, never a player action.
        50397200, 50606709, 50405376, 50405377, 50405378, 51384866, 50397186, 51380232,
        -- hbloop1222: 2v2 room heartbeat, scene heartbeat, client state update.
        51515469, 419430403, 50397985}) do BACKGROUND[id] = true end
    -- hbloop1222: asked by the game itself (lobby entry points, login jump, stamina, in-fight check), no tap waits on them:
    -- sent again like any other command, but no box when every try failed.
    local QUIET = {}
    for _, id in ipairs({50552835, 50561491, 51445764, 51384513, 50397193, 50606849, 50561619, 51380352, 50561616, 51384640,
        50607191}) do QUIET[id] = true end
    -- local-sdk.lua keeps the transport it found at start (local send = state.sendBytes), so its room heartbeat (push-wait
    -- wake, queue poll) never passes retrySend and any refusal of it opened the box. The transport writes
    -- state.lastTransportError right before onFailure and its errorTip, so the write itself holds the box of a background command.
    local function guardErrors(st)
        if st.narutoErrorGuard or getmetatable(st) ~= nil then return end
        local kept = st.lastTransportError
        st.lastTransportError = nil
        setmetatable(st, {
            __index = function(_, k) if k == 'lastTransportError' then return kept end end,
            __newindex = function(t, k, v)
                if k ~= 'lastTransportError' then rawset(t, k, v); return end
                kept = v
                if type(v) == 'table' and BACKGROUND[v.command] and v.status ~= 401 then
                    rawset(t, 'nextTransportTip', math.max(rawget(t, 'nextTransportTip') or 0, UE.Time.unscaledTime + 0.001))
                    v.quiet = v.status ~= nil or nil -- not reported either (client-error above); a callback that threw still is
                end
            end})
        st.narutoErrorGuard = true
        pcall(UE.Debug.Log, 'NarutoErrorGuard1222 on')
    end
    -- 429 (429r1221): the server's command queue was full, the command did not run (shinobi 21/12: ~360 of 400 boxes a minute).
    local SAFE_CODE = {[429] = true, [502] = true, [503] = true, [504] = true, [521] = true, [522] = true, [523] = true}
    -- replay1222: a try whose reply was lost (status 0, Cloudflare 520 / 524) is sent again under the same id. Short waits for
    -- the first tries: the reply is usually stuck on a dead connection and the next one opens a new one, and the game's own
    -- waiting screen gives up after about 10 s (seen on a device). The server keeps a
    -- reply for 150 s, so no try starts later than LOST_LIMIT seconds after the first.
    local LOST_WAIT, LOST_TIMEOUT, LOST_LIMIT = {0.3, 1, 2, 3}, {6, 8, 12, 20, 25}, 75
    local LOST_CODE = {[0] = true, [520] = true, [524] = true}
    local replaySeq = 0
    M.retryQ = M.retryQ or {}
    M.retryStats = M.retryStats or {resent = 0, saved = 0, gaveUp = 0}
    -- s0tip1214: the failure's request error and time taken go with the client-error report (lastTransportError.error).
    local function noteError(st, req, t0, mark)
        pcall(function()
            local e = st.lastTransportError
            if e == nil then return end
            local ok, msg = pcall(function() return req and req.error end)
            e.error = tostring(ok and msg or '') .. ' ' .. string.format('%dms', math.floor((UE.Time.realtimeSinceStartup - (t0 or 0)) * 1000))
                .. (mark and ' ' .. mark or '')
        end)
    end
    local function connectError(req)
        if req == nil then return false end
        local ok, e = pcall(function() return req.error end)
        e = ok and string.lower(tostring(e or '')) or ''
        return e:find('cannot connect', 1, true) ~= nil or e:find('refused', 1, true) ~= nil
            or e:find('resolve', 1, true) ~= nil or e:find('unreachable', 1, true) ~= nil
    end
    function M.retrySend(lower, command, body, callback, onFailure, try, token, attempt, rp)
        local st = NARUTO_LOCAL_LOGIN
        try = try or 0
        if BACKGROUND[command] then
            -- bgtip1213 (user: "ẩn luôn đi"): a background command is not resent, but its 5xx / 521-523 / connect
            -- error (a world restart) no longer opens the box either: logged, onFailure as before. 401 unchanged.
            local bent
            local t0 = UE.Time.realtimeSinceStartup
            local function bfailed(code)
                local req = bent and bent.request
                noteError(st, req, t0)
                -- s0tip1214: any failure but 401 (session end) stays silent, a timeout / dropped link (status 0) too.
                if code ~= 401 then
                    st.nextTransportTip = math.max(st.nextTransportTip or 0, UE.Time.unscaledTime + 0.001)
                    pcall(UE.Debug.Log, 'NarutoRetry ' .. tostring(command) .. ' status ' .. tostring(code) .. ' background, no box')
                end
                if onFailure ~= nil then return onFailure(code) end
            end
            -- hbloop1222: a background reply tells whether the server knows replays too (often the first one of a session)
            lower(command, body, callback and function(...)
                if st.replayOk == nil and bent and bent.request then
                    pcall(function() if tostring(bent.request:GetResponseHeader('X-Naruto-Replay') or '') == '1' then st.replayOk = true end end)
                end
                return callback(...)
            end, bfailed)
            local key = (st.transportStats or {}).sent
            bent = key and st.httpRequests and st.httpRequests[key] or nil
            return
        end
        if try == 0 then token, attempt = st.sessionToken, st.activeBattleAttempt end
        local entry
        local t0 = UE.Time.realtimeSinceStartup
        if rp == nil then
            -- unique per account and command for the 150 s the server keeps it: wall clock, run clock, counter, random
            replaySeq = replaySeq + 1
            local ok, id = pcall(function()
                return string.format('%08x%08x%08x%08x', os.time() % 0x7fffffff, math.floor(t0 * 1000) % 0x7fffffff, replaySeq, math.random(0, 0x7ffffffe))
            end)
            rp = {id = ok and #id == 32 and id or nil, lost = 0, t0 = t0}
            if replaySeq == 1 then pcall(UE.Debug.Log, 'NarutoReplay1222 id ' .. tostring(id)) end
        end
        -- timeouts are only shortened for a server that answers replays; nil = wait1219's
        local now1222 = rp.id and {id = rp.id, lost = rp.lost, timeout = st.replayOk and LOST_TIMEOUT[rp.lost + 1] or nil} or nil
        local function failed(code)
            local req = entry and entry.request
            local safe = SAFE_CODE[code] or code == 0 and connectError(req)
            local wait = safe and RETRY_WAIT[try + 1] or nil
            -- cut1224: the head of a half reply (the login's too, the first command) already tells that the server knows replays
            if st.replayOk == nil and req ~= nil then
                pcall(function() if tostring(req:GetResponseHeader('X-Naruto-Replay') or '') == '1' then st.replayOk = true end end)
            end
            if not safe and LOST_CODE[code] and st.replayOk and now1222 and now1222.sent
                and t0 - rp.t0 < LOST_LIMIT and UE.Time.realtimeSinceStartup - rp.t0 < LOST_LIMIT then
                wait = LOST_WAIT[rp.lost + 1]
                if wait then rp.lost = rp.lost + 1 end
            end
            local again = wait ~= nil and not st.sessionLost and st.sessionToken == token
            noteError(st, req, t0, again and 'resend' or code ~= 401 and (QUIET[command] and 'quiet' or 'box') or nil)
            -- refused commands wait apart from each other (every client refused in one burst used to come back together)
            if again and safe then wait = wait * (0.6 + 0.8 * math.random()) end
            if again then
                local now = UE.Time.unscaledTime
                st.nextTransportTip = math.max(st.nextTransportTip or 0, now + 0.001)
                M.retryStats.resent = M.retryStats.resent + 1
                M.retryQ[#M.retryQ + 1] = {now + wait, function()
                    if st.sessionToken ~= token or st.sessionLost then return end
                    M.retrySend(lower, command, body, callback, onFailure, try + 1, token, attempt, rp)
                end}
                pcall(UE.Debug.Log, 'NarutoRetry ' .. tostring(command) .. ' status ' .. tostring(code) .. ' try ' .. tostring(try + 1))
                return
            end
            if try > 0 then M.retryStats.gaveUp = M.retryStats.gaveUp + 1 end
            pcall(function()
                UE.Debug.Log('NarutoRetry ' .. tostring(command) .. ' status ' .. tostring(code) .. ' not resent (try '
                    .. tostring(try) .. ', ' .. tostring(req and req.error or '') .. ')')
            end)
            if QUIET[command] and code ~= 401 then st.nextTransportTip = math.max(st.nextTransportTip or 0, UE.Time.unscaledTime + 0.001) end
            if onFailure ~= nil then return onFailure(code) end
        end
        local cb = callback
        if callback ~= nil then
            cb = function(...)
                if try > 0 then M.retryStats.saved = M.retryStats.saved + 1 end
                -- replay1222: known from every reply (a rolled-back server stops answering it)
                local req = entry and entry.request
                local was = st.replayOk
                if req ~= nil then pcall(function() st.replayOk = tostring(req:GetResponseHeader('X-Naruto-Replay') or '') == '1' end) end
                if was ~= st.replayOk then pcall(UE.Debug.Log, 'NarutoReplay1222 server ' .. tostring(st.replayOk) .. ' sent ' .. tostring(now1222 and now1222.sent)) end
                return callback(...)
            end
        end
        local keep = st.activeBattleAttempt
        if try > 0 then st.activeBattleAttempt = attempt end
        st.replayNow = now1222
        local ok, e = pcall(lower, command, body, cb, failed)
        st.replayNow = nil
        if try > 0 then st.activeBattleAttempt = keep end
        if not ok then error(e, 0) end
        local key = (st.transportStats or {}).sent
        entry = key and st.httpRequests and st.httpRequests[key] or nil
    end
    function M.retryInstall()
        local st = NARUTO_LOCAL_LOGIN
        if st == nil then return end
        pcall(guardErrors, st)
        if st.sendBytes == nil or not st.narutoSendHook or st.narutoRetryHook then return end
        local lower = st.sendBytes
        st.sendBytes = function(command, body, callback, onFailure)
            local f = M.retrySend
            if f == nil then return lower(command, body, callback, onFailure) end
            return f(lower, command, body, callback, onFailure)
        end
        st.narutoRetryHook = true
    end
    local tickR = M.tick
    M.tick = function(...)
        local q = M.retryQ
        if #q > 0 then
            local now = UE.Time.unscaledTime
            for i = #q, 1, -1 do
                if now >= q[i][1] then
                    local fn = table.remove(q, i)[2]
                    local ok, e = pcall(fn)
                    if not ok then warn('retry', e) end
                end
            end
        end
        if not (NARUTO_LOCAL_LOGIN or {}).narutoRetryHook then pcall(M.retryInstall) end
        return tickR(...)
    end
end
-- keeplogin1219 (user 19/12: "người chơi hay quên mật khẩu lắm nên bạn làm luôn cho kỹ nhé" / "mình giữ vĩnh viễn luôn đi").
-- 1. The APK transport (local-transport.lua sessionLost) answers ANY HTTP 401 of a game command by deleting the saved session
--    (PlayerPrefs naruto.local.session / .expires) and rebooting to the login screen: the whole-game maintenance (MaintenanceGate,
--    401 {maintenance}) made every player type the password again. onFailure runs right before sessionLost, and sessionLost
--    returns at once when state.sessionLost is set, so here a 401 sets it first and asks GET /local-auth/me with the same token:
--    200 (the token is still good: maintenance) = a maintenance box, then the same reboot with the saved session KEPT (the login
--    screen restores it, ENTER_ZONE shows the maintenance text); 401 (kick / ban / password change) or no answer that says so =
--    exactly the APK's way (session deleted, "登录已失效，请重新登录"). A network failure keeps the session (the server decides
--    again at the next launch).
-- 2. Sessions used to end 30 days after the last password login. The server now issues 10-year sessions; at launch a saved
--    session with less than a year left is swapped for one by POST /local-auth/renew (only the saved copy changes; the running
--    game keeps the token it has, which stays valid until its own expiry).
do
    local T = {
        vi = 'Máy chủ đang bảo trì. Vui lòng quay lại sau.',
        en = 'The server is under maintenance. Please come back later.',
        th = 'เซิร์ฟเวอร์กำลังปรับปรุง กรุณากลับมาใหม่ภายหลัง',
        id = 'Server sedang dalam pemeliharaan. Silakan kembali nanti.',
        ms = 'Pelayan sedang diselenggara. Sila kembali kemudian.',
        pt = 'O servidor está em manutenção. Volte mais tarde.',
        ja = 'サーバーはメンテナンス中です。後ほどお越しください。',
        ko = '서버 점검 중입니다. 나중에 다시 와 주세요.',
        zh = '服务器维护中，请稍后再来。',
    }
    local function reboot(st)
        if st.sessionLost ~= true then return end
        st.sessionLost = 'out'; st.sessionToken = nil; st.sdkRecord = nil
        if not pcall(function() CS.KH.KHGlobalExt.RebootGame() end) then pcall(function() UE.Application.Quit() end) end
    end
    local function box(st, text)
        local function out() reboot(st) end
        if not pcall(function() CS.KH.UIAPI.ShowMsgOK(text, '确定', out, '提示', out) end) then
            if not pcall(function() CS.KH.KHUtilForLua.ShowMsgOKCancel(text, nil, out, nil, out) end) then out() end
        end
    end
    function M.keepLoginLost(token)
        local st = NARUTO_LOCAL_LOGIN
        if st == nil or st.sessionLost or NARUTO_SERVER_URL == nil then return end
        st.sessionLost = true
        local req = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. '/local-auth/me', 'GET')
        req.downloadHandler = UE.Networking.DownloadHandlerBuffer()
        req:SetRequestHeader('Authorization', 'Bearer ' .. tostring(token or ''))
        req.timeout = 8
        req:SendWebRequest():completed('+', function(_)
            local code = 0
            pcall(function() code = req.responseCode end)
            pcall(function() req:Dispose() end)
            pcall(UE.Debug.Log, 'NarutoKeepLogin 401 -> me ' .. tostring(code))
            if code == 401 then
                UE.PlayerPrefs.DeleteKey('naruto.local.session'); UE.PlayerPrefs.DeleteKey('naruto.local.expires'); UE.PlayerPrefs.Save()
                box(st, '登录已失效，请重新登录')
            else
                box(st, T[M.tc] or T.en)
            end
        end)
    end
    function M.keepLoginInstall()
        local st = NARUTO_LOCAL_LOGIN
        if st == nil or st.sendBytes == nil or not st.narutoRetryHook or st.narutoKeepLogin then return end
        local lower = st.sendBytes
        st.sendBytes = function(command, body, callback, onFailure)
            local token = st.sessionToken
            local function failed(code)
                if code == 401 and M.keepLoginLost ~= nil then pcall(M.keepLoginLost, token) end
                if onFailure ~= nil then return onFailure(code) end
            end
            return lower(command, body, callback, failed)
        end
        st.narutoKeepLogin = true
    end
    -- 2. renew the saved session once per launch
    function M.keepLoginRenew()
        if M.keepRenewDone or NARUTO_SERVER_URL == nil then return end
        local token = UE.PlayerPrefs.GetString('naruto.local.session', '')
        if token == '' then return end
        M.keepRenewDone = true
        local expires = UE.PlayerPrefs.GetString('naruto.local.expires', '')
        -- DateTimeOffset.Parse is not callable from this xLua ("invalid arguments to Parse"): the server's UTC ISO time is read here
        local ok, left = pcall(function()
            local y, mo, d, h, mi, s = expires:match('^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)')
            y, mo, d = tonumber(y), tonumber(mo), tonumber(d)
            if mo <= 2 then y = y - 1 end
            local era = y // 400
            local yoe = y - era * 400
            local doy = (153 * (mo + (mo > 2 and -3 or 9)) + 2) // 5 + d - 1
            local days = era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 719468
            return days * 86400 + tonumber(h) * 3600 + tonumber(mi) * 60 + tonumber(s) - os.time()
        end)
        if ok and (left <= 0 or left > 365 * 86400) then return end
        pcall(UE.Debug.Log, 'NarutoKeepLogin renew: ' .. tostring(ok) .. ' ' .. tostring(left) .. ' ' .. tostring(expires))
        local req = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. '/local-auth/renew', 'POST')
        req.uploadHandler = UE.Networking.UploadHandlerRaw('')
        req.downloadHandler = UE.Networking.DownloadHandlerBuffer()
        req:SetRequestHeader('Authorization', 'Bearer ' .. token)
        req.timeout = 10
        req:SendWebRequest():completed('+', function(_)
            pcall(function()
                if req.responseCode ~= 200 then pcall(UE.Debug.Log, 'NarutoKeepLogin renew ' .. tostring(req.responseCode)); return end
                local j = CS.MiniJSON.Json.Deserialize(req.downloadHandler.text)
                local nt, ne = tostring(j:get_Item('token') or ''), tostring(j:get_Item('expiresUtc') or '')
                -- only if the saved session is still the one sent (the player may have logged in as someone else meanwhile)
                if nt ~= '' and UE.PlayerPrefs.GetString('naruto.local.session', '') == token then
                    UE.PlayerPrefs.SetString('naruto.local.session', nt)
                    if ne ~= '' then UE.PlayerPrefs.SetString('naruto.local.expires', ne) end
                    UE.PlayerPrefs.Save()
                    pcall(UE.Debug.Log, 'NarutoKeepLogin renewed until ' .. ne)
                end
            end)
            pcall(function() req:Dispose() end)
        end)
    end
    local tickK = M.tick
    M.tick = function(...)
        local st = NARUTO_LOCAL_LOGIN
        if st and not st.narutoKeepLogin then pcall(M.keepLoginInstall) end
        if not M.keepRenewDone and NARUTO_SERVER_URL ~= nil then pcall(M.keepLoginRenew) end
        return tickK(...)
    end
end
-- mail1129 (user 29/11: "register should also store an e-mail, login gets forgot password"). The APK's local-login.lua
-- builds the 登录 / 注册 dialog in the pooled MsgBox; this pack adds to it, hot (no new APK):
--  * 注册: an e-mail field under the password; the account is created as before, then right after the login answer the
--    e-mail goes to POST /local-auth/email with the new session (state.onAuthSuccess is looked up at call time).
--  * 登录: a "Forgot password?" link: POST /local-auth/forgot {username} → the server mails a reset link (AccountMail.cs).
-- The two buttons of the login window are re-bound once per window (the original delegate runs first, then A.augment).
do
    local A = M.mail1129 or {}
    M.mail1129 = A
    local T = {
        zh = {accName = '账号', pwName = '密码', accPh = '请输入账号', accPhReg = '4–15位字母或数字', pwPh = '请输入密码', pwPhReg = '至少6个字符', emailPh = 'name@gmail.com', emailNote = '忘记密码时用此邮箱重置密码', email = '邮箱', badEmail = '请输入有效的邮箱', forgot = '忘记密码？', needName = '请先输入账号',
            sending = '发送中…', sent = '重置链接已发送至 {1}', noEmail = '该账号未绑定邮箱，请联系客服。',
            noAcct = '账号不存在', wait = '已发送至 {1}，请在 {2} 秒后重试', mailOff = '暂未开放邮箱找回密码，请联系客服。',
            sendFail = '邮件发送失败，请稍后再试', many = '尝试次数过多，请稍后再试'},
        en = {accName = 'Account', pwName = 'Password', accPh = 'Enter account', accPhReg = '4–15 letters or digits', pwPh = 'Enter password', pwPhReg = 'At least 6 characters', emailPh = 'name@gmail.com', emailNote = 'This e-mail is used to reset your password if you forget it', email = 'E-mail', badEmail = 'Please enter a valid e-mail', forgot = 'Forgot password?', needName = 'Enter your account name first',
            sending = 'Sending…', sent = 'A reset link was sent to {1}', noEmail = 'This account has no e-mail. Please contact support.',
            noAcct = 'Account not found', wait = 'Already sent to {1}. Try again in {2} s', mailOff = 'Password reset by e-mail is not available yet. Please contact support.',
            sendFail = 'Could not send the e-mail, please try again later', many = 'Too many attempts, please try again later'},
        vi = {accName = 'Tài khoản', pwName = 'Mật khẩu', accPh = 'Nhập tài khoản', accPhReg = '4–15 chữ hoặc số', pwPh = 'Nhập mật khẩu', pwPhReg = 'Ít nhất 6 ký tự', emailPh = 'ten@gmail.com', emailNote = 'Email này dùng để lấy lại mật khẩu khi bạn quên', email = 'Email', badEmail = 'Vui lòng nhập email hợp lệ', forgot = 'Quên mật khẩu?', needName = 'Hãy nhập tên tài khoản trước',
            sending = 'Đang gửi…', sent = 'Đã gửi link đặt lại mật khẩu tới {1}', noEmail = 'Tài khoản này chưa có email. Hãy liên hệ CSKH.',
            noAcct = 'Không tìm thấy tài khoản', wait = 'Đã gửi tới {1}. Thử lại sau {2} giây', mailOff = 'Chưa mở lấy lại mật khẩu qua email. Hãy liên hệ CSKH.',
            sendFail = 'Không gửi được email, vui lòng thử lại sau', many = 'Thử quá nhiều lần, vui lòng thử lại sau'},
        th = {accName = 'บัญชี', pwName = 'รหัสผ่าน', accPh = 'กรอกชื่อบัญชี', accPhReg = 'ตัวอักษรหรือตัวเลข 4–15 ตัว', pwPh = 'กรอกรหัสผ่าน', pwPhReg = 'อย่างน้อย 6 ตัวอักษร', emailPh = 'name@gmail.com', emailNote = 'อีเมลนี้ใช้กู้คืนรหัสผ่านเมื่อคุณลืม', email = 'อีเมล', badEmail = 'กรุณากรอกอีเมลให้ถูกต้อง', forgot = 'ลืมรหัสผ่าน?', needName = 'กรุณากรอกชื่อบัญชีก่อน',
            sending = 'กำลังส่ง…', sent = 'ส่งลิงก์ตั้งรหัสผ่านใหม่ไปที่ {1} แล้ว', noEmail = 'บัญชีนี้ยังไม่มีอีเมล กรุณาติดต่อฝ่ายบริการ',
            noAcct = 'ไม่พบบัญชี', wait = 'ส่งไปที่ {1} แล้ว ลองใหม่ใน {2} วินาที', mailOff = 'ยังไม่เปิดการตั้งรหัสผ่านใหม่ทางอีเมล กรุณาติดต่อฝ่ายบริการ',
            sendFail = 'ส่งอีเมลไม่สำเร็จ กรุณาลองใหม่ภายหลัง', many = 'ลองหลายครั้งเกินไป กรุณาลองใหม่ภายหลัง'},
        id = {accName = 'Akun', pwName = 'Kata sandi', accPh = 'Masukkan akun', accPhReg = '4–15 huruf atau angka', pwPh = 'Masukkan kata sandi', pwPhReg = 'Minimal 6 karakter', emailPh = 'nama@gmail.com', emailNote = 'Email ini dipakai untuk memulihkan kata sandi jika lupa', email = 'Email', badEmail = 'Masukkan email yang valid', forgot = 'Lupa kata sandi?', needName = 'Masukkan nama akun dulu',
            sending = 'Mengirim…', sent = 'Tautan atur ulang dikirim ke {1}', noEmail = 'Akun ini belum punya email. Hubungi CS.',
            noAcct = 'Akun tidak ditemukan', wait = 'Sudah dikirim ke {1}. Coba lagi dalam {2} dtk', mailOff = 'Atur ulang lewat email belum tersedia. Hubungi CS.',
            sendFail = 'Email gagal dikirim, coba lagi nanti', many = 'Terlalu banyak percobaan, coba lagi nanti'},
        ms = {accName = 'Akaun', pwName = 'Kata laluan', accPh = 'Masukkan akaun', accPhReg = '4–15 huruf atau nombor', pwPh = 'Masukkan kata laluan', pwPhReg = 'Sekurang-kurangnya 6 aksara', emailPh = 'nama@gmail.com', emailNote = 'E-mel ini digunakan untuk memulihkan kata laluan jika terlupa', email = 'E-mel', badEmail = 'Sila masukkan e-mel yang sah', forgot = 'Lupa kata laluan?', needName = 'Masukkan nama akaun dahulu',
            sending = 'Menghantar…', sent = 'Pautan tetapan semula dihantar ke {1}', noEmail = 'Akaun ini tiada e-mel. Sila hubungi khidmat pelanggan.',
            noAcct = 'Akaun tidak ditemui', wait = 'Sudah dihantar ke {1}. Cuba lagi dalam {2} saat', mailOff = 'Tetapan semula melalui e-mel belum dibuka. Sila hubungi khidmat pelanggan.',
            sendFail = 'E-mel tidak dapat dihantar, sila cuba lagi nanti', many = 'Terlalu banyak cubaan, sila cuba lagi nanti'},
        pt = {accName = 'Conta', pwName = 'Senha', accPh = 'Digite a conta', accPhReg = '4–15 letras ou números', pwPh = 'Digite a senha', pwPhReg = 'Mínimo de 6 caracteres', emailPh = 'nome@gmail.com', emailNote = 'Este e-mail serve para recuperar a senha se você esquecer', email = 'E-mail', badEmail = 'Digite um e-mail válido', forgot = 'Esqueceu a senha?', needName = 'Digite o nome da conta primeiro',
            sending = 'Enviando…', sent = 'Link de redefinição enviado para {1}', noEmail = 'Esta conta não tem e-mail. Fale com o suporte.',
            noAcct = 'Conta não encontrada', wait = 'Já enviado para {1}. Tente de novo em {2} s', mailOff = 'A redefinição por e-mail ainda não está disponível. Fale com o suporte.',
            sendFail = 'Não foi possível enviar o e-mail, tente mais tarde', many = 'Muitas tentativas, tente mais tarde'},
        ja = {accName = 'アカウント', pwName = 'パスワード', accPh = 'アカウントを入力', accPhReg = '英数字4～15文字', pwPh = 'パスワードを入力', pwPhReg = '6文字以上', emailPh = 'name@gmail.com', emailNote = 'パスワードを忘れた時の再設定に使います', email = 'メールアドレス', badEmail = '正しいメールアドレスを入力してください', forgot = 'パスワードを忘れた', needName = '先にアカウント名を入力してください',
            sending = '送信中…', sent = '再設定リンクを {1} に送信しました', noEmail = 'このアカウントにはメールが未登録です。サポートにお問い合わせください。',
            noAcct = 'アカウントが見つかりません', wait = '{1} に送信済みです。{2}秒後に再試行してください', mailOff = 'メールでの再設定はまだ利用できません。サポートにお問い合わせください。',
            sendFail = 'メールを送信できませんでした。後でもう一度お試しください', many = '試行回数が多すぎます。後でもう一度お試しください'},
        ko = {accName = '계정', pwName = '비밀번호', accPh = '계정 입력', accPhReg = '영문/숫자 4~15자', pwPh = '비밀번호 입력', pwPhReg = '6자 이상', emailPh = 'name@gmail.com', emailNote = '비밀번호를 잊었을 때 복구에 사용됩니다', email = '이메일', badEmail = '올바른 이메일을 입력하세요', forgot = '비밀번호 찾기', needName = '먼저 계정 이름을 입력하세요',
            sending = '보내는 중…', sent = '재설정 링크를 {1}(으)로 보냈습니다', noEmail = '이 계정에는 이메일이 없습니다. 고객센터에 문의하세요.',
            noAcct = '계정을 찾을 수 없습니다', wait = '{1}(으)로 이미 보냈습니다. {2}초 후 다시 시도하세요', mailOff = '이메일 비밀번호 재설정은 아직 지원되지 않습니다. 고객센터에 문의하세요.',
            sendFail = '이메일을 보내지 못했습니다. 잠시 후 다시 시도하세요', many = '시도 횟수가 너무 많습니다. 잠시 후 다시 시도하세요'},
    }
    local function L(key, ...)
        local s = (T[M.tc] or T.en)[key] or T.en[key] or key
        local args = {...}
        return (gsub(s, '{(%d)}', function(i) return tostring(args[tonumber(i)] or '') end))
    end
    local function trim(s) return (match(tostring(s or ''), '^%s*(.-)%s*$')) end
    local function validEmail(e)
        return #e <= 254 and match(e, '^[^@%s]+@[^@%s]+%.[^@%s][^@%s]+$') ~= nil and not find(e, '..', 1, true)
    end
    local function quote(s) return '"' .. gsub(gsub(tostring(s), '\\', '\\\\'), '"', '\\"') .. '"' end
    local function post(path, json, token, done)
        local r = UE.Networking.UnityWebRequest(NARUTO_SERVER_URL .. path, 'POST')
        r.downloadHandler = UE.Networking.DownloadHandlerBuffer()
        r.uploadHandler = UE.Networking.UploadHandlerRaw(CS.System.Text.Encoding.UTF8:GetBytes(json))
        r:SetRequestHeader('Content-Type', 'application/json')
        r:SetRequestHeader('X-Naruto-Lang', tostring(M.code or 'en'))
        if token then r:SetRequestHeader('Authorization', 'Bearer ' .. token) end
        r.timeout = 25
        A.inflight = A.inflight or {}
        A.inflight[r] = true
        r:SendWebRequest():completed('+', function(_)
            local ok, e = pcall(function()
                local d
                pcall(function() d = CS.MiniJSON.Json.Deserialize(r.downloadHandler.text) end)
                done(tonumber(r.responseCode) or 0, d)
            end)
            if not ok then warn('mail1129 http', e) end
            A.inflight[r] = nil
            pcall(function() r:Dispose() end)
        end)
    end
    local function jv(d, k) local ok, v = pcall(function() if d ~= nil and d:ContainsKey(k) then return d:get_Item(k) end end); return ok and v or nil end

    -- the objects this pack added to the pooled MsgBox
    local function clear()
        for _, k in ipairs({'emailLabel', 'forgotLabel', 'noteLabel'}) do
            if A[k] ~= nil then pcall(function() UE.Object.Destroy(A[k].gameObject) end); A[k] = nil end
        end
        A.emailInput = nil
        -- relogin1209 (form1209): the framed rows / names this pack added, and the pooled MsgBox put back as it was
        for _, g in ipairs(A.extra or {}) do pcall(function() UE.Object.Destroy(g) end) end
        A.extra = {}
        local sv = A.saved
        if sv ~= nil then
            A.saved = nil
            pcall(function() sv.tex.height = sv.texH end)
            pcall(function() sv.paper.height = sv.paperH; sv.paper.depth = sv.paperD; sv.paper.transform.localPosition = sv.paperP end)
            pcall(function() sv.grid.localPosition = sv.gridP end)
            pcall(function()
                if sv.input ~= nil then
                    xlua.private_accessible(CS.UIInput)
                    sv.input.defaultText = sv.inputDef
                    if sv.inputDC ~= nil then sv.input.mDefaultColor = sv.inputDC end
                    if sv.inputAC ~= nil then sv.input.activeTextColor = sv.inputAC end
                end
            end)
            pcall(function() sv.acct.alignment = sv.acctAl; sv.acct.color = sv.acctC end)
        end
    end
    A.clear = clear
    -- a label like local-login.lua's labelClone (copy of the message label without its input / collider)
    local function cloneLabel(source, name, position, width, height, size, text)
        local go = UE.Object.Instantiate(source.gameObject)
        go.name = name; go.transform:SetParent(source.transform.parent, false)
        go.transform.localPosition = position; go.transform.localScale = UE.Vector3.one
        local label = go:GetComponent(typeof(CS.UILabel))
        local oldInput = go:GetComponent(typeof(CS.UIInput))
        if oldInput ~= nil then oldInput.label = label; oldInput.enabled = false; UE.Object.Destroy(oldInput) end
        local oldCollider = go:GetComponent(typeof(UE.BoxCollider))
        if oldCollider ~= nil then UE.Object.Destroy(oldCollider) end
        label.width = width; label.height = height; label.fontSize = size; label.text = text
        return label
    end
    local function moveY(t, y) local p = t.localPosition; t.localPosition = UE.Vector3(p.x, y, p.z) end

    local function hint(text) local st = NARUTO_LOCAL_LOGIN; if st and st.hint ~= nil then st.hint.text = text end end

    function A.submitRegister()
        local st = NARUTO_LOCAL_LOGIN
        if not st or not st.submit or A.emailInput == nil then return end
        local email = string.lower(trim(A.emailInput.value))
        if not validEmail(email) then hint(L('badEmail')); return end
        A.pending = {email = email, name = string.upper(trim(st.input and st.input.value))}
        st.submit()
    end

    -- id1211 (user 11/12: "trong game khi bấm quên mật khẩu lúc đăng nhập thì sẽ ra trang id đó quên mật khẩu"): the link
    -- opens the ID page's forgot screen (<server>/id/?p=forgot#/forgot: the MSDK web view drops the #fragment; backend Core/Accounts/IdPortal.cs) in the game's web view
    -- (portrait, like the top-up page), the typed account name filled in; the phone's browser when the web view cannot
    -- open. The in-dialog mail below (A.forgotMail) stays as the fallback when no page can be opened.
    function A.forgot()
        local st = NARUTO_LOCAL_LOGIN
        local name = (st and st.input ~= nil) and trim(st.input.value) or ''
        local enc = (gsub(name, '[^%w_%-]', function(c) return string.format('%%%02X', string.byte(c)) end))
        local url = NARUTO_SERVER_URL .. '/id/?l=' .. tostring(M.tc or 'en') .. '&p=forgot' .. (#name > 0 and ('&u=' .. enc) or '') .. '#/forgot'
        local ok = pcall(function()
            CS.KH.GlobalUtils.OpenURL(url, true, CS.GCloud.MSDK.MSDKWebViewOrientation.Portrait)
        end)
        if not ok then ok = pcall(UE.Application.OpenURL, url) end
        if not ok then A.forgotMail() end
    end
    function A.forgotMail()
        local st = NARUTO_LOCAL_LOGIN
        if not st or st.input == nil then return end
        local name = trim(st.input.value)
        if #name < 4 then hint(L('needName')); return end
        if A.forgotBusy then return end
        A.forgotBusy = true
        hint(L('sending'))
        post('/local-auth/forgot', '{"username":' .. quote(name) .. '}', nil, function(code, d)
            A.forgotBusy = false
            local to = tostring(jv(d, 'to') or '')
            if code == 200 then hint(L('sent', to))
            elseif code == 404 then hint(L('noAcct'))
            elseif code == 409 then hint(L('noEmail'))
            elseif code == 429 then hint(to ~= '' and L('wait', to, tostring(jv(d, 'seconds') or 120)) or L('many'))
            elseif code == 503 then hint(L('mailOff'))
            else hint(L('sendFail')) end
        end)
    end

    -- after a successful register: the e-mail with the new session
    local function afterAuth()
        local st, p = NARUTO_LOCAL_LOGIN, A.pending
        A.pending = nil
        if not st or not p or not st.register or not st.sessionToken then return end
        local acct = string.upper(trim(UE.PlayerPrefs.GetString('naruto.local.username', '')))
        if acct ~= '' and acct ~= p.name then return end
        post('/local-auth/email', '{"email":' .. quote(p.email) .. '}', st.sessionToken, function(code)
            if code ~= 200 then warn('mail1129', 'email not saved: ' .. tostring(code)) end
        end)
    end

    local function wrapState(st)
        if st.restoreAccountDialog ~= A.restoreW then
            local orig = st.restoreAccountDialog
            A.restoreW = function(...) clear(); return orig(...) end
            st.restoreAccountDialog = A.restoreW
        end
        if st.onAuthSuccess ~= A.authW then
            local orig = st.onAuthSuccess
            A.authW = function(...)
                local ok, e = pcall(afterAuth)
                if not ok then warn('mail1129 auth', e) end
                return orig(...)
            end
            st.onAuthSuccess = A.authW
        end
    end

    -- a rounded field (edge colour, cream inside), antialiased, cached by size
    A.texCache = A.texCache or {}
    function A.roundTex(w, h, r, bw)
        local key = w .. 'x' .. h .. 'r' .. r .. 'b' .. bw .. 'soft'
        local t = A.texCache[key]
        if t ~= nil and pcall(function() return t.width end) then return t end
        t = UE.Texture2D(w, h, UE.TextureFormat.RGBA32, false)
        t.wrapMode = UE.TextureWrapMode.Clamp; t.filterMode = UE.FilterMode.Bilinear
        local er, eg, eb = 0.79, 0.68, 0.5
        local fr, fg, fb = 0.97, 0.94, 0.86
        local sqrt, max, min = math.sqrt, math.max, math.min
        local function cover(x, y, x0, y0, x1, y1, rad)
            local dx = max(x0 + rad - x, 0, x - (x1 - rad))
            local dy = max(y0 + rad - y, 0, y - (y1 - rad))
            local d = sqrt(dx * dx + dy * dy)
            return min(1, max(0, rad - d + 0.5))
        end
        local cols = CS.System.Array.CreateInstance(typeof(UE.Color), w * h)
        for y = 0, h - 1 do
            for x = 0, w - 1 do
                local px, py = x + 0.5, y + 0.5
                local o = cover(px, py, 0, 0, w, h, r)
                local i = cover(px, py, bw, bw, w - bw, h - bw, max(1, r - bw))
                cols[y * w + x] = UE.Color(er + (fr - er) * i, eg + (fg - eg) * i, eb + (fb - eb) * i, o)
            end
        end
        t:SetPixels(cols); t:Apply(false, true)
        A.texCache[key] = t
        return t
    end

    function A.augment(register)
        local st = NARUTO_LOCAL_LOGIN
        if not st or st.box == nil or st.input == nil or st.passwordLabel == nil then return end
        wrapState(st)
        clear()
        A.doneTitle = st.title -- (the dialog's own title label, new for each opening)
        A.pending = nil
        local box = st.box
        local acct = box.textLabel
        local root = box.transform:Find('OpenAniContainer')
        local tex = root:Find('Texture'):GetComponent(typeof(CS.UIWidget))
        local paper = root:Find('Sprite'):GetComponent(typeof(CS.UISprite))
        local grid = root:Find('Grid')
        -- form1209 (user 09/12 "làm đăng ký đăng nhập đẹp hơn", mockup approved): a taller box (the popup art 323 -> 390,
        -- the inner paper and the button follow), each field in its own frame (LoginAtlas bg-dikuang1, sliced) with its name
        -- on the left and a placeholder; no standing hint (the hint row stays empty for 正在登录… / errors); 注册 starts
        -- empty and has a small red note under the e-mail; 登录 has 忘记密码 under the password, right.
        A.saved = {tex = tex, texH = tex.height, paper = paper, paperH = paper.height, paperD = paper.depth,
            paperP = paper.transform.localPosition, grid = grid, gridP = grid.localPosition, acct = acct,
            acctAl = acct.alignment, acctC = acct.color, input = st.input, inputDef = st.input.defaultText}
        pcall(function()
            xlua.private_accessible(CS.UIInput)
            A.saved.inputDC = st.input.mDefaultColor; A.saved.inputAC = st.input.activeTextColor
        end)
        -- (the title is a copy of the message label made just before this: its colour is the label's own)
        if st.title ~= nil then pcall(function() st.title.color = acct.color end) end
        tex.height = 390
        -- (the inner paper also covers the top of the button strip: the button goes a little lower)
        paper.height = 205; paper.depth = 28; moveY(paper.transform, 30)
        moveY(grid, -112)
        if st.title ~= nil then moveY(st.title.transform, 151) end
        local brown = UE.Color(0.36, 0.25, 0.1, 1)
        local ink = UE.Color(0.2, 0.13, 0.05, 1)
        local soft = UE.Color(0.55, 0.45, 0.32, 1)
        A.fields = {}; A.repaint = 4
        -- (UIInput.Start, a frame or two after this, takes the label's colour back: the fields are painted again then)
        function A.repaintNow()
            for _, f in ipairs(A.fields or {}) do pcall(function()
                xlua.private_accessible(CS.UIInput)
                f.input.mDefaultColor = soft; f.input.activeTextColor = ink
                if f.input.value ~= nil and f.input.value ~= '' then f.l.color = ink else f.l.color = soft end
            end) end
        end
        local function frame(y)
            local go = UE.GameObject('NarutoAccountFrame')
            go.layer = root.gameObject.layer
            go.transform:SetParent(root, false); go.transform.localPosition = UE.Vector3(0, y, 0)
            -- (user 09/12 "viền chưa đẹp" / "bo tròn nhẹ": a light cream field in a clear brown edge with softly rounded
            -- corners, drawn once into a texture of the frame's own size: UITexture here cannot slice)
            local sp = go:AddComponent(typeof(CS.UITexture))
            pcall(function() sp.shader = UE.Shader.Find('Unlit/Transparent Colored') end)
            sp.mainTexture = A.roundTex(440, 44, 9, 2)
            sp.width = 440; sp.height = 44; sp.depth = 30
            A.extra[#A.extra + 1] = go
            return sp
        end
        local function name(y, text)
            local l = cloneLabel(acct, 'NarutoAccountName', UE.Vector3(-140, y - 3, 0), 130, 34, 22, text)
            pcall(function() l.alignment = CS.NGUIText.Alignment.Left; l.overflowMethod = CS.UILabel.Overflow.ShrinkContent; l.maxLineCount = 1 end)
            pcall(function() l.effectStyle = CS.UILabel.Effect.None end)
            l.color = brown
            A.extra[#A.extra + 1] = l.gameObject
            return l
        end
        local function field(l, input, y, ph)
            moveY(l.transform, y)
            local p = l.transform.localPosition; l.transform.localPosition = UE.Vector3(62, y - 3, p.z)
            l.width = 290; l.height = 34; l.fontSize = 24
            pcall(function() l.alignment = CS.NGUIText.Alignment.Left; l.overflowMethod = CS.UILabel.Overflow.ShrinkContent; l.maxLineCount = 1 end)
            pcall(function() l.effectStyle = CS.UILabel.Effect.None end)
            l.color = ink
            local c = l.gameObject:GetComponent(typeof(UE.BoxCollider))
            if c ~= nil then c.size = UE.Vector3(420, 42, 1); c.center = UE.Vector3(-62, 0, 0) end
            -- (UIInput paints its label itself: its saved default colour for the placeholder / unfocused text, activeTextColor
            -- while typing; the value is drawn in ink, the placeholder in a soft brown)
            A.fields[#A.fields + 1] = {l = l, input = input, ph = ph}
            if input ~= nil then pcall(function()
                xlua.private_accessible(CS.UIInput)
                input.defaultText = ph; input.activeTextColor = ink; input.mDefaultColor = soft
                pcall(function() input.mDefaultText = ph end)
            end) end
            if input ~= nil and (input.value == nil or input.value == '') then l.text = ph; l.color = soft
            elseif input ~= nil then
                -- (a value already there, the saved account name: set again so UIInput repaints it in activeTextColor)
                pcall(function() local v = input.value; input.value = ''; input.value = v end)
                l.color = ink
            end
        end
        if st.hint ~= nil then pcall(function()
            st.hint.overflowMethod = CS.UILabel.Overflow.ShrinkContent; st.hint.maxLineCount = 1; st.hint.width = 440; st.hint.height = 24
            st.hint.fontSize = 21; st.hint.text = ''
            -- (user 09/12: white on the paper was hard to read: deep red, no outline)
            st.hint.color = UE.Color(0.72, 0.1, 0.04, 1); pcall(function() st.hint.effectStyle = CS.UILabel.Effect.None end)
            moveY(st.hint.transform, 116)
        end) end
        if register then
            pcall(function() st.input.value = '' end)
            local ys = {80, 30, -20}
            for _, y in ipairs(ys) do frame(y) end
            name(ys[1], L('accName')); name(ys[2], L('pwName')); name(ys[3], L('email'))
            field(acct, st.input, ys[1], L('accPhReg'))
            field(st.passwordLabel, st.passwordInput, ys[2], L('pwPhReg'))
            local label = cloneLabel(acct, 'NarutoAccountEmail', UE.Vector3(62, ys[3], 0), 290, 34, 24, '')
            local input = label.gameObject:AddComponent(typeof(CS.UIInput))
            input.label = label; input.characterLimit = 254
            pcall(function() input.inputType = CS.UIInput.InputType.Standard end)
            pcall(function() input.keyboardType = CS.UIInput.KeyboardType.EmailAddress end)
            local col = label.gameObject:AddComponent(typeof(UE.BoxCollider))
            col.size = UE.Vector3(420, 42, 1); col.center = UE.Vector3(-62, 0, 0)
            input.value = ''
            field(label, input, ys[3], L('emailPh'))
            A.emailLabel, A.emailInput = label, input
            local note = cloneLabel(acct, 'NarutoAccountEmailNote', UE.Vector3(0, -54, 0), 460, 26, 21, L('emailNote'))
            note.color = UE.Color(0.75, 0.08, 0.03, 1)
            pcall(function() note.effectStyle = CS.UILabel.Effect.None; note.alignment = CS.NGUIText.Alignment.Center end)
            pcall(function() note.overflowMethod = CS.UILabel.Overflow.ShrinkContent; note.maxLineCount = 1 end)
            A.noteLabel = note
            local cb = CS.EventDelegate.Callback(A.submitRegister)
            CS.EventDelegate.Set(box.btnOk1:GetComponent(typeof(CS.UIButton)).onClick, cb)
            CS.EventDelegate.Set(st.passwordInput.onSubmit, CS.EventDelegate.Callback(function() A.submitRegister() end))
            CS.EventDelegate.Set(input.onSubmit, CS.EventDelegate.Callback(function() A.submitRegister() end))
        else
            local ys = {74, 24}
            for _, y in ipairs(ys) do frame(y) end
            name(ys[1], L('accName')); name(ys[2], L('pwName'))
            field(acct, st.input, ys[1], L('accPh'))
            field(st.passwordLabel, st.passwordInput, ys[2], L('pwPh'))
            local label = cloneLabel(acct, 'NarutoForgotPassword', UE.Vector3(120, -18, 0), 200, 30, 21, L('forgot'))
            label.color = UE.Color(0.77, 0.35, 0, 1)
            pcall(function() label.effectStyle = CS.UILabel.Effect.None; label.alignment = CS.NGUIText.Alignment.Right end)
            pcall(function() label.overflowMethod = CS.UILabel.Overflow.ShrinkContent; label.maxLineCount = 1 end)
            local col = label.gameObject:AddComponent(typeof(UE.BoxCollider))
            col.size = UE.Vector3(200, 34, 1); col.center = UE.Vector3.zero
            local btn = label.gameObject:AddComponent(typeof(CS.UIButton))
            CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(A.forgot))
            pcall(function() label.gameObject:AddComponent(typeof(CS.UIButtonScale)) end)
            A.forgotLabel = label
        end
    end

    -- the login window's two buttons: original delegate (local-login.lua showAccountDialog), then ours
    function A.bind()
        local wins = UE.Object.FindObjectsOfType(typeof(CS.KH.ChooseLoginTypeWin))
        if wins.Length == 0 then return end
        xlua.private_accessible(CS.KH.ChooseLoginTypeWin)
        local win = wins[0]
        A.mine = A.mine or {}
        for _, pair in ipairs({{win._btnWeixin, false}, {win._btnQQ, true}}) do
            local button, register = pair[1], pair[2]
            local ub = button and button:GetComponent(typeof(CS.UIButton))
            if ub ~= nil and ub.onClick.Count > 0 then
                local mine = A.mine[register]
                if mine == nil or not ub.onClick:Contains(mine) then
                    local orig = ub.onClick[0]
                    local d = CS.EventDelegate(CS.EventDelegate.Callback(function()
                        orig:Execute()
                        local ok, e = pcall(A.augment, register)
                        if not ok then warn('mail1129 dialog', e) end
                    end))
                    ub.onClick:Clear(); ub.onClick:Add(d)
                    A.mine[register] = d
                end
            end
        end
        -- a dialog opened before the buttons were bound (the first second of the window): add to it now
        local st = NARUTO_LOCAL_LOGIN
        if st and st.box ~= nil and st.title ~= nil and st.passwordLabel ~= nil and A.doneTitle ~= st.title then A.augment(st.register == true) end
        -- the hint (some translations are wider than the paper: ja / th) is scaled down to 520 wide
        if st and st.box ~= nil and st.hint ~= nil then
            local w = st.hint.printedSize.x
            local s = (w > 520) and (520 / w) or 1
            if math.abs(st.hint.transform.localScale.x - s) > 0.01 then st.hint.transform.localScale = UE.Vector3(s, s, 1) end
        end
    end
    local lb0 = M.loginButtons
    M.loginButtons = function(...)
        local r = lb0(...)
        local ok, e = pcall(A.bind)
        if not ok and not A.warned then A.warned = true; warn('mail1129 bind', e) end
        return r
    end
end

-- copy1130 (user 30/11: "chổ này sao bị lỗi đen nè, nhiều chổ bị lắm", the selected event tab): a label's shadow /
-- outline copies (OneShadowLabel, OneBlackOutlineLabel, ...Shadow..., ...Outline...) at 0,0 inside it follow its box
-- whole: a fix that moved the label's pivot (SelectLb TopRight -> Center) left the copies' TopRight corner at its
-- centre, drawn half a box lower and left as a black smear. And a copy the game fills with another tab's name
-- (每月签到 under 周年邀请) shows its translated parent's text.
local adjCP = M.adj
local function isCopy(c, p)
    if c == nil or p == nil or c.fontSize ~= p.fontSize then return false end
    local n = c.name
    if not (find(n, 'Shadow') or find(n, 'Outline')) then return false end
    -- (iosblur1210: a copy the layout had moved itself, OneBlackOutlineLabel at -80,0 under the 189 px box of the
    -- selected 新手 tab, counts too; follow() puts it back on its parent)
    return true
end
local function follow(c, p)
    local lp = c.transform.localPosition
    if math.abs(lp.x) > 4 or math.abs(lp.y) > 4 then c.transform.localPosition = UE.Vector3(0, 0, lp.z) end
    if c.rawPivot ~= p.rawPivot then c.rawPivot = p.rawPivot end
    if c.overflowMethod ~= p.overflowMethod then c.overflowMethod = p.overflowMethod end
    if c.width ~= p.width then c.width = p.width end
    if c.height ~= p.height then c.height = p.height end
    if c.maxLineCount ~= p.maxLineCount then c.maxLineCount = p.maxLineCount end
    if c.alignment ~= p.alignment then c.alignment = p.alignment end
end
M.copyFollow = follow
function M.adj(label, zh, tr)
    local pt = label.transform.parent
    local pl = pt and pt:GetComponent(typeof(L))
    -- (lang1130: a copy took its parent's text when it was filled first: the shop's selected tab showed the previous
    -- tab's "ร้านสิทธิพิเศษ" under "โหมดเล่น"; the parent puts its own text on its copies below instead)
    local out = adjCP(label, zh, tr)
    if pl ~= nil and isCopy(label, pl) then pcall(follow, label, pl) end
    pcall(function()
        local t, v = label.transform, out or tr
        for i = 0, t.childCount - 1 do
            local c = t:GetChild(i):GetComponent(typeof(L))
            if isCopy(c, label) then
                follow(c, label)
                if type(v) == 'string' and v ~= '' and c.text ~= '' and c.text ~= v then M.ticking = true; c.text = v; M.ticking = false end
            end
        end
    end)
    return out
end

-- cal1204 (user, 04/12: "phần này chắc không cần cho chữ chạy"): the mode names on the 奖励 > 日历 rows (Act_504 titleT)
-- keep the game's own box: the clamp widened them around their centre (the start went under the icon) or they scrolled.
-- They take the short wording when there is one and shrink to the box; no growing, no scrolling.
do
    local tick0, nextCal, inCal = M.tick, 0, {}
    local SHRINK = CS.UILabel.Overflow.ShrinkContent
    local function calendarLabel(label)
        local id = M.ctx.K(label)
        local v = inCal[id]
        if v == nil then
            v = false
            if label.name == 'titleT' then
                local t, n = label.transform.parent, 0
                while t ~= nil and n < 14 do
                    if string.find(t.name, 'Act_504', 1, true) then v = true; break end
                    t, n = t.parent, n + 1
                end
            end
            inCal[id] = v
        end
        return v, id
    end
    local function fix(label, id)
        local zh = M.src[id]
        local m = M.marquee[id]
        local full = m and table.concat(m.chars) or label.text
        local base = M.grown[id] or label.width
        local s = zh and M.ctx.shortOf(zh)
        local text = full
        if s and (M.ctx.ems(full) + 0.1) * label.fontSize > base then text = s end
        if M.marquee[id] == nil and label.width == base and label.text == text and label.overflowMethod == SHRINK then return end
        M.marquee[id] = nil
        label.width = base
        label.overflowMethod = SHRINK
        if label.text ~= text then M.ticking = true; label.text = text; M.ticking = false end
    end
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextCal then
            nextCal = now + 0.25
            pcall(function()
                for id, m in pairs(M.marquee) do
                    local l = m.label
                    if l ~= nil and calendarLabel(l) then fix(l, id) end
                end
                for id, p in pairs(M.pend) do
                    local l = p.label
                    if l ~= nil and calendarLabel(l) then fix(l, id) end
                end
            end)
        end
        if tick0 then return tick0(...) end
    end
end

-- x236 (NRT đợt 12 dòng 236, 04/12): 商城 > 限定装扮 — tapping the 决斗场景 暮野苍冥 or the 表情 放马过来 goods quit the game
-- ("发生异常"): the downloaded IL hotfix Bugfix_Xianzhiliao_LimitDecorationShop.Fix_LimitDecorationShop_setMainShow_2x143
-- calls a game method by reflection with an Int32 where another type is wanted (ArgumentException "Object of type
-- 'System.Int32' cannot be converted to ..."), in every language. The static bridge LimitDecorationShop._setMainShow_2x143
-- is cleared (checked every 2 s, the hotfix domain may set it again), so the game's own setMainShow runs.
do
    local tick0, nextLds, said, broken = M.tick, 0, false, false
    M.tick = function(...)
        if not broken then
            local now = UE.Time.unscaledTime
            if now >= nextLds then
                nextLds = now + 2
                local ok, r = pcall(function()
                    local f = typeof(CS.LimitDecorationShop):GetField('_setMainShow_2x143', 40) -- NonPublic | Static
                    if f == nil then return 'nofield' end
                    if f:GetValue(nil) ~= nil then f:SetValue(nil, nil); return 'cleared' end
                    return nil
                end)
                if not ok or r == 'nofield' then
                    broken = true
                    pcall(UE.Debug.Log, 'NarutoLds stop ' .. tostring(r))
                elseif r == 'cleared' and not said then
                    said = true
                    pcall(UE.Debug.Log, 'NarutoLds cleared setMainShow bridge')
                end
            end
        end
        if tick0 then return tick0(...) end
    end
end

-- thfont1204 (NRT đợt 13 dòng 80, th: the 神器强化 artifact name on its ink stroke drew nothing): like the ninja card name
-- (17/11) and the shop / stage columns, the label keeps the game's brush bitmap font, which has no Thai glyphs. Any label
-- showing Thai text on a bitmap font gets the pack title face; the game may put its bitmap font back, so those labels are
-- checked again every 0.5 s while they show Thai.
do
    local adjTh = M.adj
    local held, tick0, nextTh = {}, M.tick, 0
    local THAI = '\224[\184\185]'
    local function swap(label)
        local tf = packFont('title')
        if tf == nil or label.bitmapFont == nil then return end
        label.bitmapFont = nil
        label.trueTypeFont = tf
    end
    function M.adj(label, zh, tr)
        local out = adjTh(label, zh, tr)
        local text = type(out) == 'string' and out or type(tr) == 'string' and tr or nil
        if M.code == 'th' and text and find(text, THAI) then
            local ok, err = pcall(function()
                if label.bitmapFont ~= nil then swap(label) end
                if label.trueTypeFont ~= nil then held[M.ctx.K(label)] = label end
            end)
            if not ok then warn('thfont', err) end
        end
        return out
    end
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextTh and next(held) ~= nil then
            nextTh = now + 0.5
            pcall(function()
                for id, l in pairs(held) do
                    local ok, keep = pcall(function()
                        if l == nil or l:Equals(nil) then return false end
                        local t = l.text or ''
                        if not find(t, THAI) then return false end
                        if l.bitmapFont ~= nil then swap(l) end
                        return true
                    end)
                    if not ok or not keep then held[id] = nil end
                end
            end)
        end
        if tick0 then return tick0(...) end
    end
end

-- sup1204 (user 04/12, via the game-update review session: "chữ hỗ trợ này cho ra fanpage nhé"): the underlined
-- 联系客服 "Hỗ trợ" link over the version line of the update / login screen (UI Root/UpdateFileView/BottomRight/Ver/FAQ:
-- UIButton + BoxCollider, Tencent's FAQ page) opens the community Fanpage instead: the first enabled "facebook" link of
-- the player's language in the web admin "Link cộng đồng" (M.communityLink, comm1121). Its collider is switched off and
-- a child "NarutoSupportHit" (BoxCollider + UIWidget + UIButton) takes the tap. Looked for once a second until hooked.
do
    local nextLook, hooked = 0, nil
    local function hook(faq)
        local col = faq:GetComponent(typeof(UE.BoxCollider))
        if col == nil then return end
        col.enabled = false
        local g = UE.GameObject('NarutoSupportHit')
        g.layer = faq.layer
        g.transform:SetParent(faq.transform, false)
        local w = g:AddComponent(typeof(CS.UIWidget))
        pcall(function()
            local d = 0
            local ws = faq:GetComponentsInChildren(typeof(CS.UIWidget), true)
            for k = 0, ws.Length - 1 do if ws[k].depth > d then d = ws[k].depth end end
            w.depth = d + 1
        end)
        local box = g:AddComponent(typeof(UE.BoxCollider))
        box.size = col.size; box.center = col.center
        local btn = g:AddComponent(typeof(CS.UIButton))
        btn.tweenTarget = nil
        pcall(function() local bs = g:AddComponent(typeof(CS.UIButtonScale)); bs.tweenTarget = faq.transform end)
        CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function()
            if M.communityLink ~= nil then M.communityLink('facebook', function(u) pcall(UE.Application.OpenURL, u) end) end
        end))
        if M.communityPrefetch ~= nil then pcall(M.communityPrefetch) end
    end
    local tickU = M.tick
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextLook then
            nextLook = now + 1
            local ok, e = pcall(function()
                if hooked ~= nil then
                    local alive = false
                    pcall(function() alive = hooked.transform:Find('NarutoSupportHit') ~= nil end)
                    if alive then return end
                    hooked = nil
                end
                local faq = UE.GameObject.Find('UI Root/UpdateFileView/BottomRight/Ver/FAQ')
                if faq == nil then return end
                if faq.transform:Find('NarutoSupportHit') == nil then hook(faq) end
                hooked = faq
            end)
            if not ok then pcall(UE.Debug.Log, 'NarutoSupport ' .. tostring(e)) end
        end
        return tickU(...)
    end
end

-- vid1205 (05/12, user via the game-update review session: "người chơi cập nhật lần đầu bị đen, xong phải tắt mở lại
-- mới có video loading"): KH.DefineExt reads game.txt once per launch and DefineExt.ReadIniConf() does not refresh the
-- login movie names. A res patch that rewrites game.txt (0.171.21.1: LoginMovieB = LoginANY) leaves the login scene
-- asking for "Movie/.mp4" until the next launch (black background). When game.txt was written after this process
-- started, restart the game once (KH.GlobalUtils.restart, the game's own) - what players did by hand. A marker with the
-- file time makes it once per game.txt, so a wrong clock can never loop.
pcall(function()
    local IO, UE_ = CS.System.IO, UE
    local dir = UE_.Application.persistentDataPath
    local path = dir .. '/' .. UE_.Application.version .. '/game.txt'
    if not IO.File.Exists(path) then return end
    local wt = IO.File.GetLastWriteTime(path)
    local age = (CS.System.DateTime.Now - wt).TotalSeconds
    if age < 0 or age >= UE_.Time.realtimeSinceStartup then return end
    local mark, stamp = dir .. '/naruto-vid-restart.txt', tostring(wt.Ticks)
    local ok, prev = pcall(IO.File.ReadAllText, mark)
    if ok and prev == stamp then return end
    pcall(IO.File.WriteAllText, mark, stamp)
    pcall(UE_.Debug.Log, string.format('NarutoVid game.txt changed %.0fs ago this launch: restart once', age))
    -- iosfix1213: on iPhone GlobalUtils.restart goes through KHGlobalExt.RebootGame (opens Safari, see iosreboot1212):
    -- the iOS restart (a notice, then the game closes; the player opens it again) instead
    if UE_.Application.platform == UE_.RuntimePlatform.IPhonePlayer then
        if M.restart0 then M.restart0() end
        return
    end
    CS.KH.GlobalUtils.restart()
end)

-- iosupd1213: the iPhone has no in-game app update (local-apk-update.lua is Android only; the IPA's ios.lua replaces it).
-- Each IPA build is known by what its bundle carries: level 2 = Frameworks/ShinobiVoice.framework (mic1213), else 1.
-- https://cdn.shinobi.asia/ios/release.json {"minLevel": n, "url": "...", "force": bool} (edit it on R2, no deploy):
-- a build below minLevel is asked once per launch, in the lobby, to update; OK opens url (default https://shinobi.asia),
-- force asks again each time the box is closed. No file / minLevel <= the build = nothing shown.
if UE.Application.platform == UE.RuntimePlatform.IPhonePlayer then
    local U = {at = UE.Time.realtimeSinceStartup + 25}
    M.iosUpdate = U
    local function level()
        local app = CS.System.IO.Path.GetDirectoryName(UE.Application.dataPath)
        return CS.System.IO.Directory.Exists(app .. '/Frameworks/ShinobiVoice.framework') and 2 or 1
    end
    local T = {vi = 'Đã có phiên bản iOS mới với tính năng mới (tin nhắn thoại...). Cập nhật ngay?',
        zh = '新的iOS版本已发布，包含新功能（语音消息等）。立即更新？',
        en = 'A new iOS version with new features (voice messages...) is available. Update now?',
        th = 'มีเวอร์ชัน iOS ใหม่พร้อมฟีเจอร์ใหม่ (ข้อความเสียง...) อัปเดตเลยไหม?',
        id = 'Versi iOS baru dengan fitur baru (pesan suara...) sudah tersedia. Perbarui sekarang?',
        ms = 'Versi iOS baharu dengan ciri baharu (mesej suara...) telah tersedia. Kemas kini sekarang?',
        pt = 'Uma nova versão para iOS com novos recursos (mensagens de voz...) está disponível. Atualizar agora?',
        ja = '新機能（ボイスメッセージなど）を含む新しいiOS版があります。今すぐ更新しますか？',
        ko = '새 기능(음성 메시지 등)이 포함된 새 iOS 버전이 있습니다. 지금 업데이트할까요?'}
    local tick0 = M.tick
    M.tick = function(...)
        tick0(...)
        if U.done or UE.Time.realtimeSinceStartup < U.at then return end
        local ok, e = pcall(function()
            if U.req == nil then
                U.lv = level()
                U.req = UE.Networking.UnityWebRequest.Get('https://cdn.shinobi.asia/ios/release.json?t=' .. os.time())
                U.req.timeout = 15
                U.req:SendWebRequest()
                return
            end
            if U.cfg == nil then
                if not U.req.isDone then return end
                local r = U.req
                -- (a test copy in Documents/naruto-ios-release.json wins over the CDN file)
                local tp = UE.Application.persistentDataPath .. '/naruto-ios-release.json'
                local text = CS.System.IO.File.Exists(tp) and CS.System.IO.File.ReadAllText(tp)
                if not text and r.responseCode ~= 200 then U.done = true; r:Dispose(); return end
                local d = CS.MiniJSON.Json.Deserialize(text or r.downloadHandler.text)
                r:Dispose()
                local function f(k) local o, v = pcall(function() return d:get_Item(k) end); return o and v or nil end
                local url = tostring(f('url') or '')
                if not url:match('^https://[%w%-%.]+[/%w%-%._~%%:?=&+#]*$') or #url > 300 then url = 'https://shinobi.asia' end
                U.cfg = {min = tonumber(f('minLevel')) or 0, url = url, force = f('force') == true}
                UE.Debug.Log('NarutoIosUpdate level ' .. U.lv .. ' min ' .. U.cfg.min)
                if U.cfg.min <= U.lv then U.done = true end
                return
            end
            -- in the lobby (PlayerBarUI shown, as the tutorial_complete event checks), not in the new-player guide, no other box open
            if U.open or UE.Object.FindObjectsOfType(typeof(CS.UIMsgBox)).Length > 0 then return end
            local lobby, guide = false, false
            pcall(function()
                local bar = CS.KH.KHUIManager.LuaGetInstance():FindWindowBy('PlayerBarUI')
                lobby = bar ~= nil and bar.gameObject.activeInHierarchy
            end)
            -- (NewUserGuidePlugin.IsGuideRunning stays true in a veteran's lobby: InNewUserGuide only)
            pcall(function() guide = CS.KH.KHUtil.InNewUserGuide() == true end)
            if not lobby or guide then U.at = UE.Time.realtimeSinceStartup + 5; return end
            U.open = true
            local function go() pcall(UE.Application.OpenURL, U.cfg.url) end
            local function closed()
                U.open = false
                if U.cfg.force then U.at = UE.Time.realtimeSinceStartup + 3 else U.done = true end
            end
            CS.KH.KHUtilForLua.ShowMsgOKCancel(T[M.tc] or T.en, nil, function() go(); closed() end, nil, closed)
        end)
        if not ok then U.done = true; pcall(UE.Debug.Log, 'NarutoIosUpdate ' .. tostring(e)) end
    end
end

-- (canh1207c) the scene picker sizes its name sprites again right after setting them: for 1.5 s after a name is set
-- they are widened every frame (titleWide), so no narrow frame shows before the periodic check
do
    local tick0 = M.tick
    M.tick = function(...)
        tick0(...)
        if M.ttlUntil == nil then return end
        if UE.Time.unscaledTime >= M.ttlUntil then M.ttlSp, M.ttlUntil = {}, nil; return end
        M.ttlTick = true
        for sp in pairs(M.ttlSp) do
            if not pcall(titleWide, sp) then M.ttlSp[sp] = nil end
        end
        M.ttlTick = false
    end
end


-- art1209 (user 09/12: "thay nút đăng ký đăng nhập thành cái trong này", drawn art in the pack, en when a language has
-- none): ui-btn-login / ui-btn-register over the login screen's two buttons (btn_weixinlogin / btn_qqlogin: their sprite
-- and label switched off, the art a UITexture in the same Container so the press scale still works), ui-title-login /
-- ui-title-register in place of the account dialog's title label (alpha 0, the art beside it), and ui-community (the
-- Facebook / Discord / Telegram badge) in place of the login screen's 扫码 icon and the lobby's 微社区 house (their
-- sprite component off: a widget's alpha would also hide the caption under it). Files: M.dir/<lang>/<name>.png
-- (build_lang_pack.py, localization/ui-art), read once per language; checked from M.tick twice a second.
do
    local cache, sh = {}, nil
    local function tex(name)
        local key = tostring(M.code) .. '/' .. name
        local t = cache[key]
        if t ~= nil then return t or nil end
        cache[key] = false
        pcall(function()
            local path = M.dir .. '/' .. tostring(M.code) .. '/' .. name .. '.png'
            if not CS.System.IO.File.Exists(path) then return end
            local bytes = CS.System.IO.File.ReadAllBytes(path)
            local x = UE.Texture2D(2, 2, UE.TextureFormat.RGBA32, false)
            if not pcall(function() UE.ImageConversion.LoadImage(x, bytes) end) then x:LoadImage(bytes) end
            x.wrapMode = UE.TextureWrapMode.Clamp
            x.name = 'NarutoArt_' .. name
            cache[key] = x
        end)
        return cache[key] or nil
    end
    M.artTex = tex
    local function shader()
        if sh == nil then pcall(function() sh = UE.Shader.Find('Unlit/Transparent Colored') end) end
        return sh
    end
    -- the art as a UITexture child of parent (made once, kept by name); w x h, at pos
    local function art(parent, name, w, h, depth, pos, tag)
        tag = tag or 'NarutoArt'
        local old = parent:Find(tag)
        local t = tex(name)
        if t == nil then return nil end
        local ut
        if old ~= nil then
            ut = old:GetComponent(typeof(CS.UITexture))
        else
            local g = UE.GameObject(tag)
            g.layer = parent.gameObject.layer
            g.transform:SetParent(parent, false)
            ut = g:AddComponent(typeof(CS.UITexture))
            pcall(function() local s = shader(); if s ~= nil then ut.shader = s end end)
        end
        if ut.mainTexture ~= t then ut.mainTexture = t end
        if ut.width ~= w then ut.width = w end
        if ut.height ~= h then ut.height = h end
        if ut.depth ~= depth then ut.depth = depth end
        ut.transform.localPosition = pos or UE.Vector3.zero
        return ut
    end
    local function off(tr)
        if tr == nil then return end
        local w = tr:GetComponent(typeof(CS.UIWidget))
        if w ~= nil and w.enabled then w.enabled = false end
    end
    -- (a sprite whose children must still draw (the caption under the 扫码 icon): emptied as a Filled sprite at 0,
    -- not switched off: a switched-off parent widget took its caption label with it)
    local function blank(tr)
        if tr == nil then return end
        local sp = tr:GetComponent(typeof(CS.UISprite))
        if sp == nil then return end
        if sp.type ~= CS.UISprite.Type.Filled then sp.type = CS.UISprite.Type.Filled end
        if sp.fillAmount ~= 0 then sp.fillAmount = 0 end
    end
    local function button(path, name)
        local b = UE.GameObject.Find(path)
        if b == nil then return end
        local c = b.transform:Find('Container')
        if c == nil then return end
        local sp = c:Find('Sprite')
        if tex(name) == nil then return end
        local d = 3
        pcall(function() d = sp:GetComponent(typeof(CS.UIWidget)).depth end)
        off(sp); off(c:Find('Label'))
        art(c, name, 300, 76, d, UE.Vector3.zero)
    end
    local function title()
        local st = NARUTO_LOCAL_LOGIN
        local lb = st and st.box ~= nil and st.title
        if not lb or lb == nil then
            -- (title1211, user on shinobi: the pooled MsgBox kept the drawn "Đăng Nhập" after the account window closed,
            -- over the next box's own title label, "Lưu ý" on the other-device prompt): the art only while that window is open
            local ut = M.artTitleUT
            if ut ~= nil and ut.enabled then ut.enabled = false end
            return
        end
        local ok = pcall(function()
            local name = st.register == true and 'ui-title-register' or 'ui-title-login'
            local t = tex(name)
            if t == nil then return end
            local h = 58 -- (art1209b, user: the title higher and a bit bigger)
            local w = math.floor(t.width * h / t.height + 0.5)
            if w > 340 then w = 340; h = math.floor(t.height * w / t.width + 0.5) end
            local p = lb.transform.parent
            local ut = art(p, name, w, h, lb.depth, lb.transform.localPosition + UE.Vector3(0, 7, 0), 'NarutoArtTitle')
            if ut ~= nil then
                M.artTitleUT = ut
                if not ut.enabled then ut.enabled = true end
                if lb.alpha > 0 then lb.alpha = 0 end
            end
        end)
        if not ok then return end
    end
    local function icons()
        local gird = UE.GameObject.Find('UI Root/UpdateFileView/Center/LoginAnim(Clone)/zz/rt/Gird')
        local e = gird and gird.transform:Find('saoma/erweima')
        if e ~= nil and tex('ui-community') ~= nil then
            local d = 17
            pcall(function() d = e:GetComponent(typeof(CS.UIWidget)).depth end)
            blank(e)
            art(e, 'ui-community', 52, 38, d, UE.Vector3(0, 9, 0)) -- (art1209g, user: the drawn badge, here and in the lobby)
            -- (cn1221b) the other languages' caption is a text-sprite label (textsprites LoginAtlas/saoma, box 0,39 36x19
            -- of 39x59); cn has no text sprites (M.zhArt), so the blanked 扫码 sprite left the badge without one: 社区 here
            if M.zhArt and e:Find('NarutoCnCap') == nil then pcall(function()
                local sp = e:GetComponent(typeof(CS.UISprite))
                local w, h = sp.width, sp.height
                local kx, ky = w / 39, h / 59
                local g = UE.GameObject('NarutoCnCap')
                g.layer = e.gameObject.layer
                g.transform:SetParent(e, false)
                g.transform.localPosition = UE.Vector3(18 * kx - sp.pivotOffset.x * w, (1 - sp.pivotOffset.y) * h - 48.5 * ky, 0)
                local lb = g:AddComponent(typeof(CS.UILabel))
                local src = nil
                pcall(function()
                    local ls = gird.transform.root:GetComponentsInChildren(typeof(CS.UILabel), true)
                    for i = 0, ls.Length - 1 do
                        local x = ls[i]
                        if x.trueTypeFont ~= nil or x.bitmapFont ~= nil then src = x; break end
                    end
                end)
                if src ~= nil then
                    if src.trueTypeFont ~= nil then lb.trueTypeFont = src.trueTypeFont else lb.bitmapFont = src.bitmapFont end
                end
                lb.fontSize = math.max(14, math.floor(17 * ky + 0.5))
                lb.width = math.floor(44 * kx + 0.5); lb.height = math.floor(22 * ky + 0.5)
                pcall(function() lb.overflowMethod = CS.UILabel.Overflow.ShrinkContent end)
                pcall(function() lb.alignment = CS.NGUIText.Alignment.Center end)
                lb.color = UE.Color(0.99, 0.99, 0.99, 1)
                pcall(function() lb.effectStyle = CS.UILabel.Effect.Outline; lb.effectColor = UE.Color(0, 0, 0, 1) end)
                lb.depth = d + 2
                lb.text = '社区'
            end) end
        end
        local h = UE.GameObject.Find('ElementEntry_weishequ')
        local box = h and (h.transform:Find('ScaleContainer') or h.transform)
        local ic = box and box:Find('icon')
        if ic ~= nil and tex('ui-community') ~= nil then
            local d, pos, w = 10, ic.localPosition, 45
            pcall(function() local x = ic:GetComponent(typeof(CS.UIWidget)); d = x.depth; w = x.width end)
            blank(ic)
            local aw = math.floor(w * 1.35 + 0.5)
            art(box, 'ui-community', aw, math.floor(aw * 185 / 255 + 0.5), d, pos)
        end
    end
    local tickA, nextA = M.tick, 0
    M.tick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextA then
            nextA = now + 0.5
            -- gv1215 (shinobi 15/12, black screen in 段位赛 human games, ~23%): Common3v3VSLoadingView.FirstOpenWindow calls
            -- GlamourValueView:SetGlamourLevelFire(), which int.Parse-s its ValueLab text; the language layer had turned that
            -- "2" into "2 giây", the parse threw and the loading screen never finished (both players, relay forfeit). Every
            -- GlamourValueView's SetGlamourLevelFire() goes through a pcall here: on a failure the digits are put back and
            -- the level overload (int) sets the fire, as the original would have.
            if not M._gvwrap then
                local gok, gerr = pcall(function()
                    local gs = UE.Object.FindObjectsOfType(typeof(CS.GlamourValueView))
                    if gs == nil or gs.Length == 0 then return end
                    local mt = getmetatable(gs[0])
                    local idx = mt and mt.__index
                    if idx == nil then return end
                    local function get(o, k) if type(idx) == 'function' then return idx(o, k) end return idx[k] end
                    local fire = function(self, ...)
                        local f = get(self, 'SetGlamourLevelFire')
                        if select('#', ...) > 0 then return f(self, ...) end
                        local ok = pcall(f, self)
                        if ok then return end
                        local lab = self.ValueLab
                        local d = lab ~= nil and string.match(tostring(lab.text), '%d+')
                        if d then
                            pcall(function() lab.text = d end)
                            pcall(f, self, tonumber(d))
                        end
                    end
                    mt.__index = function(o, k) if k == 'SetGlamourLevelFire' then return fire end return get(o, k) end
                    M._gvwrap = true
                end)
                if not gok and not M._gve then M._gve = true; UE.Debug.LogError('gv1215 ' .. tostring(gerr)) end
            end
            local ok, e = pcall(function()
                -- (wxbtn1215, iOS player: only "Đăng Ký" on the login screen) the stock window hides the WeChat button
                -- when WeChat is not installed on an iPhone; that button is our "Đăng Nhập": shown again beside 注册
                pcall(function()
                    -- (GameObject.Find still hands back the switched-off button here: its activeSelf is what tells)
                    local qq = UE.GameObject.Find('UI Root/Container/Login_choosetype/Container/btnpanel/btn_qqlogin')
                    if qq ~= nil and qq.activeInHierarchy then
                        local w = qq.transform.parent:Find('btn_weixinlogin')
                        if w ~= nil and not w.gameObject.activeSelf then w.gameObject:SetActive(true) end
                    end
                end)
                button('UI Root/Container/Login_choosetype/Container/btnpanel/btn_weixinlogin', 'ui-btn-login')
                button('UI Root/Container/Login_choosetype/Container/btnpanel/btn_qqlogin', 'ui-btn-register')
                icons()
                -- (age1209, user 09/12: the 12+ age badge is not tappable, APK and IPA: its collider off, the badge stays)
                local ag = UE.GameObject.Find('UI Root/UpdateFileView/BottomRight/Ver/12age')
                local col = ag and ag:GetComponent(typeof(UE.Collider))
                if col ~= nil and col.enabled then col.enabled = false end
            end)
            if not ok and not M.artWarned then M.artWarned = true; pcall(UE.Debug.Log, 'NarutoArt ' .. tostring(e)) end
        end
        pcall(title)
        return tickA(...)
    end
end
-- (iosblur1210, user on iPhone: "nhiều chỗ bị nhoè") a scrolling label (M.marquee) changes its text every step: its
-- shadow / outline copies kept the whole line under the moving slice, a smeared double text ("Quà đăng nhập mười ngày"
-- on the selected 新手 tab, the "Trang bị" heading). The copies take the parent's text and box at each step.
do
    local tickMC, kids = M.tick, setmetatable({}, {__mode = 'k'})
    local LBL = typeof(L)
    M.tick = function(...)
        local r = tickMC(...)
        pcall(function()
            for _, m in pairs(M.marquee) do
                local label = m.label
                if label ~= nil and not label:Equals(nil) and label.gameObject.activeInHierarchy then
                    local list = kids[label]
                    if list == nil then
                        list = {}
                        local t = label.transform
                        for i = 0, t.childCount - 1 do
                            local c = t:GetChild(i):GetComponent(LBL)
                            if c ~= nil and (find(c.name, 'Shadow') or find(c.name, 'Outline')) then
                                list[#list + 1] = c
                                M.marquee[K(c)] = nil -- (the copy scrolls with its parent, not on its own)
                            end
                        end
                        kids[label] = list
                    end
                    local v = label.text
                    for _, c in ipairs(list) do
                        if not c:Equals(nil) and c.text ~= v then
                            M.copyFollow(c, label)
                            M.ticking = true; c.text = v; M.ticking = false
                        end
                    end
                end
            end
        end)
        return r
    end
end
-- (iosblur1210) InterativeOutline (effect 3) draws copies of the glyphs on a circle of mOutlineRadius px: sized for
-- thick Chinese strokes, around the thin pack fonts a 4-5 px ring showed as dotted, jagged edges ("Đội Bảy Tập Hợp", the
-- selected team card: brown text, cream ring r4, dark ring r5). A label drawn with a pack font gets 0.6x the radii
-- (the layered look kept); the game's own radius comes back with the game font.
do
    local adjOR, r0 = M.adj, setmetatable({}, {__mode = 'k'})
    function M.adj(label, zh, tr)
        local out = adjOR(label, zh, tr)
        pcall(function()
            local f = label.trueTypeFont
            local pack = out and f ~= nil and find(f.name, '^NarutoFont%-') ~= nil
            local o = r0[label]
            if pack and label.effectStyle:GetHashCode() == 3 then
                if o == nil then o = label.mOutlineRadius; r0[label] = o end
                local r = math.max(1, math.floor(o * 0.6 * 10 + 0.5) / 10)
                if math.abs(label.mOutlineRadius - r) > 0.01 then label.mOutlineRadius = r; label:MarkAsChanged() end
            elseif o ~= nil then
                r0[label] = nil
                label.mOutlineRadius = o; label:MarkAsChanged()
            end
        end)
        return out
    end
end

-- (expkg1210 undo, 10/12) a first version of this block (deployed 10/12 04:45) set PlayerPrefs ExPkgDownLoaded_1 on
-- iPhone from the 999 folder - wrong: expansion pack 1 is Library/AppData/1 (Movie/ = the ultimate cinematics, 494 mp4,
-- ~1.3 GB), not 999. With the flag on and the folder missing the game would never download the pack. Undo it on every
-- device that got it (marker Documents/naruto-expkg-restart.txt) when the pack folder is not really there.
pcall(function()
    local UE_, IO = UE, CS.System.IO
    if UE_.Application.platform ~= UE_.RuntimePlatform.IPhonePlayer then return end
    local mark = UE_.Application.persistentDataPath .. '/naruto-expkg-restart.txt'
    if not IO.File.Exists(mark) then return end
    local E = CS.KH.ExpandPackManager
    local dir = IO.Path.GetDirectoryName(UE_.Application.persistentDataPath) .. '/Library/AppData/1/Movie'
    if E.isDownLoaded(1) and not IO.Directory.Exists(dir) then
        E.setDownLoaded(1, false)
        UE_.PlayerPrefs.Save()
        pcall(UE_.Debug.Log, 'NarutoExpkg undo: pack 1 flag off (folder 1/Movie missing)')
    end
    pcall(IO.File.Delete, mark)
end)

-- (winflash1210, user 10/12: "chữ trắng trắng chạy không khớp với chữ chiến thắng" + "còn chỗ nào thì ẩn tiếp") victory
-- views flash white glow pieces shaped like the Chinese 胜/利 (sprites win_000N_sheng / win_000N_li: BattleWinView2,
-- MirageBattleResult, TeamPVEBattleResult, SurvivalChallBattleWinView) over the drawn "CHIẾN THẮNG"/"VICTORY" image.
-- Any language but zh: every 0.1 s, for each such view that is open, keep those pieces off (the badge itself stays).
do
    local tick0 = M.tick
    local VIEWS = {'BattleWinView2', 'MirageBattleResult', 'TeamPVEBattleResult', 'TeamPVEBattleResultView',
        'SurvivalChallBattleWinView', 'MirageBattleResultView'}
    local UISprite = CS.UISprite
    local seen = {}
    local function pieces(root)
        local id = root:GetInstanceID()
        local list = seen[id]
        if list == nil then
            list = {}
            local arr = root:GetComponentsInChildren(typeof(UISprite), true)
            for k = 0, arr.Length - 1 do
                local sp = arr[k]
                local n = sp.spriteName
                if n and (string.find(n, '^win_%d+_sheng') or string.find(n, '^win_%d+_li')) then list[#list + 1] = sp.gameObject end
            end
            seen[id] = list
        end
        return list
    end
    M.tick = function(...)
        tick0(...)
        local code = M.loaded or M.code
        if code == nil or code == 'zh' or code == 'cn' then return end
        local t = UE.Time.unscaledTime
        if t < (M.winFlashAt or 0) then return end
        M.winFlashAt = t + .1
        pcall(function()
            for _, v in ipairs(VIEWS) do
                local root = UE.GameObject.Find(v)
                if root ~= nil then
                    for _, g in ipairs(pieces(root)) do
                        if g ~= nil and g.activeSelf then g:SetActive(false) end
                    end
                end
            end
        end)
    end
end

-- (taskrow1210, user 10/12 iPhone: Phần Thưởng / NV ngày cards read "Số lần: 2/10  t năng: 4/20") TaskPageCellItemV2 card
-- row point/ProgressLabel (left pivot; child titleLabel2 "Số lần:" right pivot at -2) + point/titleLabel "活跃度：" (right
-- pivot at x 46, a 51 px ClampContent box -> the translation marqueed) + its numLabel (left pivot at +4). The label is kept
-- whole (FIX.guideTip via fixOf); here the row is centred on the card from the real widths, every 0.25 s while
-- TaskPanelView2 is open, any language but zh.
do
    local tick0 = M.tick
    local UILabel = CS.UILabel
    local cache = {}
    local function rows(root)
        local id = root:GetInstanceID()
        local c = cache[id]
        local t = UE.Time.unscaledTime
        if c == nil or t > c.at then
            c = {at = t + 2, list = {}}
            local arr = root:GetComponentsInChildren(typeof(UILabel), true)
            for k = 0, arr.Length - 1 do
                local l = arr[k]
                local pt = l.transform.parent
                if l.name == 'titleLabel' and pt ~= nil and pt.name == 'point' then
                    local prog = pt:Find('ProgressLabel')
                    local pl = prog and prog:GetComponent(typeof(UILabel))
                    local sl = prog and prog:Find('titleLabel2')
                    sl = sl and sl:GetComponent(typeof(UILabel))
                    local nl = l.transform:Find('numLabel')
                    nl = nl and nl:GetComponent(typeof(UILabel))
                    if pl and sl and nl then c.list[#c.list + 1] = {l, pl, sl, nl} end
                end
            end
            cache[id] = c
        end
        return c.list
    end
    M.tick = function(...)
        tick0(...)
        local code = M.loaded or M.code
        if code == nil or code == 'zh' or code == 'cn' then return end
        local t = UE.Time.unscaledTime
        if t < (M.taskRowAt or 0) then return end
        M.taskRowAt = t + .25
        pcall(function()
            local root = UE.GameObject.Find('TaskPanelView2')
            if root == nil then return end
            for _, r in ipairs(rows(root)) do
                local tl, pl, sl, nl = r[1], r[2], r[3], r[4]
                if tl ~= nil and pl ~= nil and tl.gameObject.activeInHierarchy and pl.gameObject.activeInHierarchy then
                    if tl.overflowMethod ~= UILabel.Overflow.ResizeFreely then tl.overflowMethod = UILabel.Overflow.ResizeFreely end
                    local a, b, cw, d = 2 + sl.width, pl.width, tl.width, 4 + nl.width
                    local gap = 22
                    local x0 = -(a + b + gap + cw + d) / 2
                    local pp, tp = pl.transform.localPosition, tl.transform.localPosition
                    local px, tx = math.floor(x0 + a + .5), math.floor(x0 + a + b + gap + cw + .5)
                    if math.abs(pp.x - px) > .5 then pl.transform.localPosition = UE.Vector3(px, pp.y, pp.z) end
                    if math.abs(tp.x - tx) > .5 then tl.transform.localPosition = UE.Vector3(tx, tp.y, tp.z) end
                end
            end
        end)
    end
end

-- (guidepre1210, user 10/12 iPhone: the yellow novice hints ran past their frame, text shifted right by a different amount
-- each time) cause: UINewUserGuideTipsView._setLabel / _setLabelV2 size the frame (bg = label + bgAddWidth) and place it
-- from the arrow side with the CHINESE line; the translation landed on the label afterwards, 2-3x longer. A per-frame
-- resize (guidebox1210, first try) fought the game's own Update/trackTarget placement. Now the content is translated
-- before the game lays the hint out, so its own maths fits the real line. Any language but zh.
function M.installGuideTip()
    if M.guideTipHooked then return end
    M.guideTipHooked = true
    local ok, e = pcall(function()
        local V = CS.UINewUserGuideTipsView
        xlua.private_accessible(V)
        local function tr(s) local ok2, r = pcall(M.translate, s); return ok2 and type(r) == 'string' and r ~= '' and r or s end
        hooks.gtip3 = CS.ILRuntime.ILBridge(function(args)
            local self, content, x, y = args[0], args[1], args[2], args[3]
            V.__setLabel_3x75 = nil
            local ok2, e2 = pcall(function() self:_setLabel(tr(content), x, y) end)
            V.__setLabel_3x75 = hooks.gtip3
            if not ok2 then error(e2, 0) end
        end)
        V.__setLabel_3x75 = hooks.gtip3
        hooks.gtip2 = CS.ILRuntime.ILBridge(function(args)
            local self, content, pos = args[0], args[1], args[2]
            V.__setLabelV2_2x126 = nil
            local ok2, e2 = pcall(function() self:_setLabelV2(tr(content), pos) end)
            V.__setLabelV2_2x126 = hooks.gtip2
            if not ok2 then error(e2, 0) end
        end)
        V.__setLabelV2_2x126 = hooks.gtip2
    end)
    if not ok then warn('hook guidetip', e) end
end
if M.code ~= 'zh' and not M.zhArt then M.installGuideTip() end

-- dot32 r111 (sheet đợt 32, tester: "tắt tab bạn nền tảng"): invite windows (团本 room etc.) have side tabs Grid/tab0..3
-- 游戏好友 / 平台好友 / 组织 / 最近; 平台好友 lists QQ / WeChat friends, which this server has none of, so tab1 is hidden when its
-- label is first translated and the grid closes the gap (the window classes' OnOpenWindow bridges are never called).
function M.hidePlatTab(t)
    local tab = t.parent and t.parent.parent
    local grid = tab and tab.parent
    if tab == nil or grid == nil or tab.name ~= 'tab1' or grid.name ~= 'Grid' or not tab.gameObject.activeSelf then return end
    local pos = {}
    for i = 1, grid.childCount - 1 do pos[i] = grid:GetChild(i).localPosition end
    tab.gameObject:SetActive(false)
    local ug = grid:GetComponent(typeof(CS.UIGrid))
    if ug ~= nil then ug.hideInactive = true; ug:Reposition()
    else for i = 2, grid.childCount - 1 do grid:GetChild(i).localPosition = pos[i - 1] end end
    pcall(M.hideWxBtn, grid)
end

-- dot33 r41 (sheet đợt 33: "MỜI BẠN WECHAT" in the invite window): our players have no WeChat; the image button under the
-- friend list goes, as the 平台好友 tab above: InviteBtnWX / InviteBtnQQ under OpenAniContainer/Bottom and under
-- ExtComponents/ComponentCommonExtView/BottomSwitch/Common (5564 11/12).
local function wxName(n) return n == 'InviteBtnWX' or n == 'InviteBtnQQ' end
function M.hideWxBtn(grid)
    local root = grid
    while root ~= nil and not string.find(root.name, 'CommonInvitation', 1, true) do root = root.parent end
    if root == nil then return end
    local function walk(tr, depth)
        for i = 0, tr.childCount - 1 do
            local c = tr:GetChild(i)
            if wxName(c.name) then c.gameObject:SetActive(false) elseif depth < 8 then walk(c, depth + 1) end
        end
    end
    walk(root, 0)
end

-- dot33 r105/r147 (sheet đợt 33: 更换忍者 of the team dungeon shows 通灵兽 / 秘卷): the original's screen for the team
-- dungeons (goc-r105-2) has only the ninja list + 查看信息 + 确认, no 忍者 / 通灵兽 / 秘卷 tabs and no 通灵兽 / 秘卷 row
-- (the server only uses the ninja). CommonTeamSettingMainView takes those from the opener's ComponmentValidityFlag; here
-- they go when the team room (TeamDuplicateMemberView) is the window under it.
function M.teamNinjaOnly(t)
    local root = t
    while root ~= nil and not string.find(root.name, 'CommonTeamSetting', 1, true) do root = root.parent end
    local ui = root and root.parent
    if ui == nil then return end
    local team = false
    for i = 0, ui.childCount - 1 do
        local c = ui:GetChild(i)
        if string.find(c.name, 'TeamDuplicateMember', 1, true) and c.gameObject.activeInHierarchy then team = true; break end
    end
    if M.pathLog then local s = {} for i = 0, ui.childCount - 1 do s[#s + 1] = ui:GetChild(i).name end
        UE.Debug.Log('NarutoPath r105 ' .. root.name .. ' in ' .. ui.name .. ' team=' .. tostring(team) .. ' : ' .. table.concat(s, ' | ')) end
    if not team then return end
    local function hide(tr, names)
        for i = 0, tr.childCount - 1 do
            local c = tr:GetChild(i)
            if names[c.name] then c.gameObject:SetActive(false) else hide(c, names) end
        end
    end
    hide(root, {TabNinja = true, TabPsy = true, TabScr = true, SkillEquiped = true})
end

-- dot33 r40 (sheet đợt 33: menu "Thêm người" → "Mời WeChat"): the 3-line pop-up (OpMatching / OpFriendInvite /
-- OpPingTaiInvite under Sprite) loses its WeChat line; the frame shrinks by one line pitch, its bottom edge stays.
function M.hideWxOp(t)
    local op = t.parent and t.parent.parent
    local box = op and op.parent
    local panel = box and box.parent
    if op == nil or box == nil or panel == nil or op.name ~= 'OpPingTaiInvite' or not op.gameObject.activeSelf then return end
    op.gameObject:SetActive(false)
    M.wxOpDone = M.wxOpDone or {}
    local id = box:GetInstanceID()
    if M.wxOpDone[id] then return end
    local fr = box:Find('OpFriendInvite')
    if fr == nil then return end
    local step = fr.localPosition.y - op.localPosition.y
    if step <= 0 then return end
    M.wxOpDone[id] = true
    -- InvitePanel: the frame is the sibling "Sprite" with a UISprite (136x152), the lines sit in the other "Sprite"
    for i = 0, panel.childCount - 1 do
        local c = panel:GetChild(i)
        local sp = c ~= box and c.name == 'Sprite' and c:GetComponent(typeof(CS.UISprite)) or nil
        if sp ~= nil and tostring(sp) ~= 'null' then
            local q, p = c.localPosition, sp.pivotOffset.y
            sp.height = sp.height - math.floor(step + 0.5)
            c.localPosition = UE.Vector3(q.x, q.y - step * p, q.z)
            break
        end
    end
    local bp = box.localPosition
    box.localPosition = UE.Vector3(bp.x, bp.y - step, bp.z)
end


-- dollar1211 (user 11/12 via the main session: "Như ô tiền, + mở Nạp"): a 4th money cell on the lobby bar (PlayerBarUI),
-- after the gold ingot and before the 充值 button (frog "Nạp"): the account's $ wallet balance ("$12.99", the same in every
-- language); its + (and the cell) open our top-up page (W.openTopup). The cell is a copy of the rightmost money cell (same
-- frame, size, font) one cell pitch further right; the copy's own behaviours (KH entries / money items that would write the
-- ingot count into it again) are removed, its icon is a "$" in the cell's font until the drawn icon exists. The 充值 button
-- moves right by the same pitch. The balance comes from W.balance (wallet replies, the 充值 window, W.refresh); after the
-- top-up page opened, it is asked again every 5 s for 15 min (the page is another activity: the game is paused while it
-- shows, so the first ask after it closes comes at once). Checked from M.tick once a second.
do
    local W = M.wallet
    local D = M.dollarCell or {}
    M.dollarCell = D
    local NAME = 'NarutoDollarCell'
    local KEEP = {UISprite = true, UILabel = true, UITexture = true, UIWidget = true, UIButton = true, UIButtonScale = true,
        UIButtonColor = true, UIEventListener = true, UIPanel = true}
    local function log(s) pcall(UE.Debug.Log, 'NarutoDollar ' .. tostring(s)) end
    local function iid(t) return t ~= nil and t:GetInstanceID() or nil end
    local function lca(a, b)
        local seen, t = {}, a
        while t ~= nil do seen[iid(t)] = true; t = t.parent end
        t = b
        while t ~= nil do if seen[iid(t)] then return t end; t = t.parent end
    end
    local function childUnder(p, t)
        local pid = iid(p)
        while t ~= nil and t.parent ~= nil and iid(t.parent) ~= pid do t = t.parent end
        return t
    end
    local function rel(root, t)
        local names, rid = {}, iid(root)
        while t ~= nil and iid(t) ~= rid do table.insert(names, 1, t.name); t = t.parent end
        if t == nil then return nil end
        return table.concat(names, '/')
    end
    local function under(root, t)
        local rid = iid(root)
        while t ~= nil do if iid(t) == rid then return true end; t = t.parent end
        return false
    end
    local function findRel(root, path) if path == nil then return nil end; if path == '' then return root end; return root:Find(path) end
    local function forget(lab)
        pcall(function()
            local id = lab:GetInstanceID()
            for _, t in ipairs({M.src, M.pend, M.relaid, M.last, M.seen2, M.redo, M.marquee, M.grown}) do if type(t) == 'table' then t[id] = nil end end
        end)
    end
    -- diagnostics (logcat NarutoDollar): the bar's money cells and its 充值 button, once per bar
    local function dump(root, depth, pre)
        if depth < 0 or root == nil then return end
        local names = {}
        local comps = root:GetComponents(typeof(UE.Component))
        for i = 0, comps.Length - 1 do if comps[i] ~= nil then names[#names + 1] = comps[i]:GetType().Name end end
        local extra = ''
        local w = root:GetComponent(typeof(CS.UIWidget))
        if w ~= nil then extra = format(' %dx%d d%d', w.width, w.height, w.depth) end
        local sp = root:GetComponent(typeof(CS.UISprite))
        if sp ~= nil then extra = extra .. ' sp=' .. tostring(sp.atlas and sp.atlas.name) .. ':' .. tostring(sp.spriteName) end
        local lb = root:GetComponent(typeof(L))
        if lb ~= nil then extra = extra .. ' txt=' .. tostring(lb.text) end
        local p = root.localPosition
        log(format('%s%s (%.0f,%.0f) [%s]%s%s', pre, root.name, p.x, p.y, table.concat(names, ','), extra, root.gameObject.activeSelf and '' or ' OFF'))
        for i = 0, root.childCount - 1 do dump(root:GetChild(i), depth - 1, pre .. '  ') end
    end
    -- the 充值 button: a bar label whose source text is 充值 (or the translated word)
    local function frogOf(bar)
        local labs = bar.gameObject:GetComponentsInChildren(typeof(L), true)
        local want = translate and translate('充值') or nil
        for i = 0, labs.Length - 1 do
            local l = labs[i]
            local zh = type(M.src) == 'table' and M.src[l:GetInstanceID()] or nil
            if zh == '充值' or l.text == '充值' or (want ~= nil and l.text == want) then return l end
        end
    end
    D.frogOf = frogOf -- (chatdot1224)
    local function shiftRect(root, dx, dy)
        -- anchored widgets: their offsets move with them (a plain localPosition would be put back by the anchors)
        dy = dy or 0
        local rects = root:GetComponentsInChildren(typeof(CS.UIRect), true)
        local anchored = false
        for i = 0, rects.Length - 1 do
            local r = rects[i]
            if r.isAnchored then
                for _, a in ipairs({r.leftAnchor, r.rightAnchor}) do
                    if dx ~= 0 and a ~= nil and a.target ~= nil and not under(root, a.target) then a.absolute = a.absolute + math.floor(dx + 0.5); anchored = true end
                end
                for _, a in ipairs({r.bottomAnchor, r.topAnchor}) do
                    if dy ~= 0 and a ~= nil and a.target ~= nil and not under(root, a.target) then a.absolute = a.absolute + math.floor(dy + 0.5); anchored = true end
                end
                pcall(function() r:ResetAndUpdateAnchors() end)
            end
        end
        if not anchored then local p = root.localPosition; root.localPosition = UE.Vector3(p.x + dx, p.y + dy, p.z) end
    end
    local function openTop() if W ~= nil and W.openTopup ~= nil then W.openTopup() end end
    local function build(bar)
        local labs = {}
        for _, k in ipairs({'lEnergy', 'lGold', 'lGems'}) do
            local l = bar[k]
            if l ~= nil and l.gameObject.activeInHierarchy then labs[#labs + 1] = l end
        end
        if #labs < 2 then return log('money labels missing') end
        table.sort(labs, function(a, b) return a.transform.position.x < b.transform.position.x end)
        local src, prev = labs[#labs], labs[#labs - 1]
        local P = lca(src.transform, prev.transform)
        if P == nil then return log('no common parent') end
        local sc, pc = childUnder(P, src.transform), childUnder(P, prev.transform)
        local pitch = sc.localPosition.x - pc.localPosition.x
        log(format('bar %s P=%s src=%s prev=%s pitch=%.0f screen=%dx%d', bar.name, rel(bar.transform, P) or '?', sc.name, pc.name, pitch, UE.Screen.width, UE.Screen.height))
        if not D.dumped then D.dumped = true; dump(P, 3, '') end
        local old = P:Find(NAME)
        if old ~= nil then UE.Object.Destroy(old.gameObject) end
        local g = UE.Object.Instantiate(sc.gameObject)
        g.name = NAME
        g.transform:SetParent(P, false)
        g.transform.localPosition = sc.localPosition
        g.transform.localScale = sc.localScale
        local comps = g:GetComponentsInChildren(typeof(UE.MonoBehaviour), true)
        for i = comps.Length - 1, 0, -1 do
            local c = comps[i]
            if c ~= nil and not KEEP[c:GetType().Name] then pcall(UE.Object.DestroyImmediate, c) end
        end
        -- owner 11/12: a 16:9 screen (LDPlayer, tablets) has no room for a 4th cell in the row (it would sit under the event
        -- icons on the right): the cell goes under the gold ingot cell there and the 充值 button stays. Wide phones (iPhone
        -- 19.5:9, most Android 20:9, ratio >= 2.1) keep it in the row, the 充值 button one pitch further right.
        local wide = UE.Screen.width >= UE.Screen.height * 2.1
        if wide then shiftRect(g.transform, pitch)
        else
            local fh = 0
            local ws = g:GetComponentsInChildren(typeof(CS.UIWidget), true)
            for i = 0, ws.Length - 1 do if ws[i].height > fh and ws[i].height < 120 and ws[i].width >= ws[i].height * 2 then fh = ws[i].height end end
            shiftRect(g.transform, 0, -((fh > 0 and fh or 50) - 7)) -- the frame (143x50), not the 100x100 number widgets
        end
        log('place ' .. (wide and 'row' or 'below'))
        local lab = findRel(g.transform, rel(sc, src.transform))
        lab = lab and lab:GetComponent(typeof(L))
        if lab == nil then UE.Object.Destroy(g); return log('label not found in the copy') end
        forget(lab)
        -- the icon: the copy's sprite left of the label nearest to it (not the frame)
        local lx = lab.transform.position.x
        local icon, best = nil, math.huge
        local sps = g:GetComponentsInChildren(typeof(CS.UISprite), true)
        for i = 0, sps.Length - 1 do
            local s = sps[i]
            local dx = lx - s.transform.position.x
            if dx > 0 and s.width < s.height * 2 and dx < best then icon, best = s, dx end
        end
        -- owner 11/12: the drawn "$" (localization/ui-art/all/ui-dollar.png, every language) in place of the ingot icon,
        -- as high as that icon; the "$" in the cell's font only when the art is missing from the pack.
        -- (own texture with mipmaps + trilinear: the 256 px art drawn ~40 px high would alias without them)
        if D.art == nil then
            D.art = false
            pcall(function()
                local path = M.dir .. '/' .. tostring(M.code) .. '/ui-dollar.png'
                if not CS.System.IO.File.Exists(path) then return end
                local bytes = CS.System.IO.File.ReadAllBytes(path)
                local x = UE.Texture2D(2, 2, UE.TextureFormat.RGBA32, true)
                if not pcall(function() UE.ImageConversion.LoadImage(x, bytes) end) then x:LoadImage(bytes) end
                x.wrapMode = UE.TextureWrapMode.Clamp
                x.filterMode = UE.FilterMode.Trilinear
                x.anisoLevel = 2
                x.name = 'NarutoDollarArt'
                D.art = x
            end)
        end
        local art = icon ~= nil and D.art or nil
        if art ~= nil then
            icon.enabled = false
            local ig = UE.GameObject('NarutoDollarIcon')
            ig.layer = g.layer
            ig.transform:SetParent(icon.transform.parent, false)
            ig.transform.localPosition = icon.transform.localPosition
            local ut = ig:AddComponent(typeof(CS.UITexture))
            pcall(function() local sh = UE.Shader.Find('Unlit/Transparent Colored'); if sh ~= nil then ut.shader = sh end end)
            ut.mainTexture = art
            local h = math.floor(icon.height * 0.92)
            ut.height = h
            ut.width = math.floor(h * art.width / art.height + 0.5)
            ut.depth = icon.depth
            D.icon = ut
        elseif icon ~= nil then
            icon.enabled = false
            local ig = UE.GameObject('NarutoDollarIcon')
            ig.layer = g.layer
            ig.transform:SetParent(icon.transform.parent, false)
            ig.transform.localPosition = icon.transform.localPosition
            local il = ig:AddComponent(typeof(L))
            il.trueTypeFont = lab.trueTypeFont; il.bitmapFont = lab.bitmapFont
            il.fontSize = math.floor(icon.height * 0.9)
            il.overflowMethod = CS.UILabel.Overflow.ResizeFreely
            il.alignment = CS.NGUIText.Alignment.Center
            il.pivot = CS.UIWidget.Pivot.Center
            il.color = UE.Color(1, 0.84, 0.3, 1)
            pcall(function() il.effectStyle = CS.UILabel.Effect.Outline; il.effectColor = UE.Color(0.35, 0.2, 0.02, 1); il.effectDistance = UE.Vector2(1.5, 1.5) end)
            il.depth = icon.depth
            il.text = '$'
            D.icon = il
        end
        -- the + and the frame open the top-up page
        local cols = g:GetComponentsInChildren(typeof(UE.BoxCollider), true)
        for i = 0, cols.Length - 1 do
            local go = cols[i].gameObject
            local btns = go:GetComponents(typeof(CS.UIButton))
            for j = 0, btns.Length - 1 do pcall(function() btns[j].onClick:Clear() end) end
            CS.UIEventListener.Get(go).onClick = function(_) openTop() end
        end
        if cols.Length == 0 then
            local box = g:AddComponent(typeof(UE.BoxCollider))
            box.size = UE.Vector3(math.abs(pitch) * 0.9, 50, 1)
            CS.UIEventListener.Get(g).onClick = function(_) openTop() end
        end
        D.cell, D.label, D.bar, D.pitch = g, lab, iid(bar), pitch
        -- the 充值 button one pitch further right
        local fl = wide and frogOf(bar) or nil
        if not wide then
        elseif fl ~= nil then
            local root = fl.transform
            while root.parent ~= nil and iid(root.parent) ~= iid(bar.transform) and not under(root.parent, src.transform) and root.parent.childCount <= 3 do root = root.parent end
            log('frog ' .. tostring(rel(bar.transform, root)) .. ' at ' .. format('%.0f', root.position.x))
            if not D.dumpedFrog then D.dumpedFrog = true; dump(root, 2, 'frog ') end
            local wp = P:TransformVector(UE.Vector3(pitch, 0, 0))
            local dx = root.parent:InverseTransformVector(wp).x
            if D.frogId ~= iid(root) then shiftRect(root, dx); D.frogId = iid(root) end
        else
            log('frog not found')
        end
        D.update()
    end
    function D.update()
        if D.label == nil then return end
        local ok = pcall(function()
            D.cell:SetActive(W == nil or W.enabled ~= false)
            D.label.text = W ~= nil and W.balance ~= nil and W.fmt(W.balance) or '$--'
        end)
        if not ok then D.label, D.cell = nil, nil end
    end
    if W ~= nil and not W.dollarWrapped then
        -- (the wallet block above redefines these on every load; the wrapper is set again after it)
        local sb0, ot0 = W.showBalance, W.openTopup
        W.showBalance = function(...) local r = sb0(...); pcall(D.update); return r end
        W.openTopup = function(...) D.pollUntil = UE.Time.unscaledTime + 900; D.poll = UE.Time.unscaledTime + 5; return ot0(...) end
    end
    function D.check(now)
        local ui = CS.KH.KHUIManager.LuaGetInstance()
        local bar = ui:FindWindowBy('PlayerBarUI')
        if bar == nil or bar.gameObject == nil or not bar.gameObject.activeInHierarchy then return end
        local alive = D.cell ~= nil and pcall(function() return D.cell.activeSelf end) and D.bar == iid(bar)
        if not alive then
            D.cell, D.label, D.frogId = nil, nil, nil
            local ok, e = pcall(build, bar)
            if not ok then log('build ' .. tostring(e)) end
            if W ~= nil and W.balance == nil and now >= (D.ask or 0) then D.ask = now + 30; pcall(W.refresh) end
        end
        if (D.pollUntil or 0) > now and now >= (D.poll or 0) and W ~= nil then D.poll = now + 5; pcall(W.refresh) end
    end
    local tick0 = M.tick
    M.tick = function(...)
        tick0(...)
        local now = UE.Time.unscaledTime
        if now < (D.next or 0) then return end
        D.next = now + 1
        local ok, e = pcall(D.check, now)
        if not ok and not D.warned then D.warned = true; log('check ' .. tostring(e)) end
    end
end

-- chatdot1224 (user 24/12): an agent answered in the top-up page's chat -> a red dot on the lobby's "$" cell (not on the frog) and
-- the "Nạp" link of the 充值 window, and one line of text per new answer. GET /local-pay/chat {unread, live}: once 15 s after
-- the lobby is up; again only while the player has a conversation (live, last 3 days): every 10 s for
-- 15 minutes after the top-up page was opened or an answer came, else every 30 s; and 5 s after the
-- top-up page was opened (the game is paused while it shows, so that is right after it closes). A server without the
-- endpoint is asked again after 10 minutes. The dot is our own sprite (the game's CustomRedPoint keeps its own state).
-- blink1224 (user: easy to miss, but no lag): the dot and the "$" icon beat for half a second every 3 s, at most 15 steps a second
-- (each step rebuilds the bar's NGUI geometry); without unread messages nothing is looked up or drawn.
do
    local W, D = M.wallet, M.dollarCell
    local C = M.chatDot or {}
    M.chatDot = C
    local NAME = 'NarutoChatDot'
    local TEXT = {vi = 'Đại lý đã trả lời bạn, mở Nạp để xem', en = 'An agent has replied. Open Top up to read it',
        cn = '代理已回复，打开充值查看', ja = '代理店から返信があります。チャージ画面で確認できます', ko = '대리점이 답장했습니다. 충전 화면에서 확인하세요',
        th = 'ตัวแทนตอบกลับแล้ว เปิดหน้าเติมเงินเพื่ออ่าน', id = 'Agen sudah membalas. Buka Isi Ulang untuk membaca',
        ms = 'Ejen telah membalas. Buka Tambah Nilai untuk membaca', pt = 'Um agente respondeu. Abra Recarregar para ler'}
    local function log(s) pcall(UE.Debug.Log, 'NarutoChatDot ' .. tostring(s)) end
    local function redAtlas(bar)
        if C.atlas ~= nil and pcall(function() return C.atlas.name end) then return C.atlas end
        local all = bar.transform.root.gameObject:GetComponentsInChildren(typeof(CS.UISprite), true)
        for i = 0, all.Length - 1 do
            if all[i].spriteName == 'bg-dian' and all[i].atlas ~= nil then C.atlas = all[i].atlas; return C.atlas end
        end
    end
    -- the dot of one host: a child of it, made when first needed; x, y in the host's units
    local function put(host, bar, x, y, size, depth)
        local t = host:Find(NAME)
        local on = (C.unread or 0) > 0
        if t == nil then
            if not on then return end
            local atlas = redAtlas(bar)
            if atlas == nil then return end
            local g = UE.GameObject(NAME)
            g.layer = host.gameObject.layer
            t = g.transform
            t:SetParent(host, false)
            local sp = g:AddComponent(typeof(CS.UISprite))
            sp.atlas = atlas
            sp.spriteName = 'bg-dian'
            sp.width, sp.height, sp.depth = size, size, depth
        end
        C.beat[#C.beat + 1] = t
        t.localPosition = UE.Vector3(x, y, 0)
        if t.gameObject.activeSelf ~= on then t.gameObject:SetActive(on) end
    end
    local function show(bar)
        C.beat = {}
        if D.cell ~= nil then
            pcall(function() put(D.cell:GetComponentInChildren(typeof(UE.BoxCollider)).transform, bar, 17, 17, 24, 60) end)
        end
        if W.view ~= nil then
            pcall(function()
                local all = W.view.gameObject:GetComponentsInChildren(typeof(UE.Transform), true)
                for i = 0, all.Length - 1 do
                    if all[i].name == 'OpenPayUrlContainer' then
                        local lb = all[i]:Find('Label'):GetComponent(typeof(CS.UILabel))
                        local p = lb.transform.localPosition
                        put(all[i], bar, p.x + lb.width + 4, p.y + 10, 20, lb.depth + 5)
                        return
                    end
                end
            end)
        end
    end
    local function beat(now)
        if now < (C.nextBeat or 0) then return end
        local on = (C.unread or 0) > 0
        if not on and not C.beating then return end
        C.beating = on
        local p = now % 3
        local k = 0
        if on and p < 0.5 then
            k = math.sin(p * 2 * math.pi)
            C.nextBeat = now + 0.066
        else
            C.nextBeat = now + (on and 3 - p or 0) -- at rest until the next beat
        end
        for _, t in ipairs(C.beat or {}) do pcall(function() local v = 1 + 0.4 * k; t.localScale = UE.Vector3(v, v, 1) end) end
        if D.icon ~= nil then pcall(function() local v = 1 + 0.25 * k; D.icon.transform.localScale = UE.Vector3(v, v, 1) end) end
    end
    local function ask(now)
        C.nextAsk = now + 600
        if C.busy and now < C.busy then return end
        C.busy = now + 15
        local token = C.token
        W.getJson('/local-pay/chat', function(d)
            C.busy = nil
            if d == nil or token ~= C.token then return end
            local n = tonumber(W.jget(d, 'unread')) or 0
            local live = W.jget(d, 'live') == true
            if n > (C.unread or 0) then W.tip(TEXT[M.code] or TEXT.en) end
            if n > (C.unread or 0) then C.hot = UE.Time.unscaledTime + 900 end
            if n ~= C.unread then log('unread ' .. n) end
            C.unread = n
            local t = UE.Time.unscaledTime
            local hot = t < (C.hot or 0) -- (also before the first message: the page may stay open over a running game)
            C.nextAsk = hot and t + 10 or live and t + 30 or math.huge
        end)
    end
    local function check(now)
        local token = (NARUTO_LOCAL_LOGIN or {}).sessionToken
        if token == nil or token == '' then return end
        if token ~= C.token then C.token, C.unread, C.nextAsk, C.busy = token, 0, nil, nil end
        if W.topupAt ~= nil and W.topupAt ~= C.topupAt then C.topupAt = W.topupAt; C.nextAsk = now + 5; C.hot = now + 900 end
        local due = C.nextAsk == nil or now >= C.nextAsk
        local on = (C.unread or 0) > 0
        if not due and not on and not C.shown then return end -- (the usual case: nothing to ask, nothing to draw)
        local bar = CS.KH.KHUIManager.LuaGetInstance():FindWindowBy('PlayerBarUI')
        if bar == nil or bar.gameObject == nil or not bar.gameObject.activeInHierarchy then return end
        if C.nextAsk == nil then C.nextAsk = now + 15; return end
        if due then ask(now) end
        if on or C.shown then show(bar); C.shown = on end
    end
    if W ~= nil and W.getJson ~= nil and D ~= nil and D.frogOf ~= nil then
        local tick0 = M.tick
        M.tick = function(...)
            tick0(...)
            local now = UE.Time.unscaledTime
            beat(now)
            if now < (C.next or 0) then return end
            C.next = now + 1
            local ok, e = pcall(check, now)
            if not ok and not C.warned then C.warned = true; log('check ' .. tostring(e)) end
        end
    end
end

-- firebase1211 / UA checklist "Naruto – Tracker tích hợp tracking (không MMP)" #16: exactly four events, Firebase Analytics
-- only (Meta / TikTok are measured by pixels on the landing page), through the APK's generic bridge
-- com.naruto.local.ShinobiTrack (logEvent / setUserProperty / setUserId / setAnalyticsEnabled). An APK without the bridge (and iOS until its build sets M.trackNative = {logEvent, setUserProperty,
-- setUserId, setAnalyticsEnabled}, same strings) sends nothing and nothing fails. Every decision is here, so a change is a
-- -LocalizationOnly deploy. install_channel (#12) is set by the bridge (start). Table: outputs/firebase-su-kien-1211.md.
--   tutorial_complete  once per install: a new role's opening tutorial is over (lobby up, no guide window for 10 s), or
--                      格斗高手 picked (the game skips the tutorial)
--   level_5            once per install: a role reaches level 5 (a new role of this install already at 5+ counts: 格斗高手)
--   d1_return          once per install: the game opened on the calendar day after the first day this code ran (install)
--   purchase           once per paid top-up order, after the server confirmed it (/local-pay/wallet "paid"):
--                      value (USD), currency, transaction_id = order number
do
    NARUTO_TRACK = NARUTO_TRACK or {} -- (survives a pack reload)
    local T = NARUTO_TRACK
    local function log(s) pcall(UE.Debug.Log, 'NarutoTrack ' .. tostring(s)) end
    -- The bridge is assets/shinobi-track.jar of the channel APKs (naruto_<ch>, 1080080005+), NOT a dex of the APK: TP kills
    -- the game when the APK has an extra classesN.dex. Copied to the app's files folder and loaded with a DexClassLoader
    -- through raw JNI (xLua cannot call AndroidJavaObject's generic methods). Android 8+ (Files.copy); anything missing ->
    -- nil, nothing sent. Every JNI call runs in its own local frame (Unity's main thread never frees local references).
    local function jniBridge()
        local J, Z = CS.UnityEngine.AndroidJNI, CS.System.IntPtr.Zero
        local jv = typeof(CS.UnityEngine.jvalue)
        local function args(...)
            local n = select('#', ...)
            local a = CS.System.Array.CreateInstance(jv, n)
            for i = 1, n do local v = CS.UnityEngine.jvalue(); v.l = select(i, ...); a[i - 1] = v end
            return a
        end
        local function failed()
            if J.ExceptionOccurred() == Z then return false end
            J.ExceptionDescribe(); J.ExceptionClear(); return true
        end
        J.PushLocalFrame(64)
        local ok, cls = pcall(function()
            local ctx = J.FindClass('android/content/Context')
            local up = J.FindClass('com/unity3d/player/UnityPlayer')
            local act = J.GetStaticObjectField(up, J.GetStaticFieldID(up, 'currentActivity', 'Landroid/app/Activity;'))
            if failed() or act == Z then return nil end
            local fileCls = J.FindClass('java/io/File')
            local dirF = J.CallObjectMethod(act, J.GetMethodID(ctx, 'getFilesDir', '()Ljava/io/File;'), args())
            local dir = J.CallStringMethod(dirF, J.GetMethodID(fileCls, 'getAbsolutePath', '()Ljava/lang/String;'), args())
            if failed() then return nil end
            local path = dir .. '/shinobi-track.jar'
            local amCls = J.FindClass('android/content/res/AssetManager')
            local am = J.CallObjectMethod(act, J.GetMethodID(ctx, 'getAssets', '()Landroid/content/res/AssetManager;'), args())
            local is = J.CallObjectMethod(am, J.GetMethodID(amCls, 'open', '(Ljava/lang/String;)Ljava/io/InputStream;'),
                args(J.NewStringUTF('shinobi-track.jar')))
            if failed() or is == Z then return nil end -- an APK without the jar
            local isCls = J.FindClass('java/io/InputStream')
            local size = J.CallIntMethod(is, J.GetMethodID(isCls, 'available', '()I'), args())
            local fi = CS.System.IO.FileInfo(path)
            if not fi.Exists or fi.Length ~= size then
                if fi.Exists then fi.Attributes = CS.System.IO.FileAttributes.Normal; fi:Delete() end
                local f = J.NewObject(fileCls, J.GetMethodID(fileCls, '<init>', '(Ljava/lang/String;)V'), args(J.NewStringUTF(path)))
                local nio = J.CallObjectMethod(f, J.GetMethodID(fileCls, 'toPath', '()Ljava/nio/file/Path;'), args())
                if failed() then return nil end -- Android 7 and older
                local files = J.FindClass('java/nio/file/Files')
                local none = J.NewObjectArray(0, J.FindClass('java/nio/file/CopyOption'), Z)
                J.CallStaticLongMethod(files, J.GetStaticMethodID(files, 'copy',
                    '(Ljava/io/InputStream;Ljava/nio/file/Path;[Ljava/nio/file/CopyOption;)J'), args(is, nio, none))
                if failed() then return nil end
                J.CallBooleanMethod(f, J.GetMethodID(fileCls, 'setReadOnly', '()Z'), args()) -- Android 14: dex must be read-only
            end
            J.CallVoidMethod(is, J.GetMethodID(isCls, 'close', '()V'), args())
            failed()
            local dcl = J.FindClass('dalvik/system/DexClassLoader')
            local loader = J.NewObject(dcl, J.GetMethodID(dcl, '<init>',
                '(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/ClassLoader;)V'),
                args(J.NewStringUTF(path), J.NewStringUTF(dir), Z, -- parent = the game's loader (its androidx classes)
                    J.CallObjectMethod(act, J.GetMethodID(ctx, 'getClassLoader', '()Ljava/lang/ClassLoader;'), args())))
            if failed() then return nil end
            local c = J.CallObjectMethod(loader, J.GetMethodID(J.FindClass('java/lang/ClassLoader'), 'loadClass',
                '(Ljava/lang/String;)Ljava/lang/Class;'), args(J.NewStringUTF('com.naruto.local.ShinobiTrack')))
            if failed() or c == Z then return nil end
            return J.NewGlobalRef(c)
        end)
        J.PopLocalFrame(Z)
        if not ok then log('bridge ' .. tostring(cls)); failed() end
        if not ok or cls == nil then return nil end
        local mids = {}
        local function call(name, ...)
            local n = select('#', ...)
            local mid = mids[name]
            if mid == nil then
                mid = J.GetStaticMethodID(cls, name, '(' .. string.rep('Ljava/lang/String;', n) .. ')V')
                if failed() then error('no method ' .. name) end
                mids[name] = mid
            end
            J.PushLocalFrame(8)
            local s = {}
            for i = 1, n do s[i] = J.NewStringUTF(tostring((select(i, ...)))) end
            J.CallStaticVoidMethod(cls, mid, args(table.unpack(s, 1, n)))
            local bad = failed()
            J.PopLocalFrame(Z)
            if bad then error('java ' .. name) end
        end
        call('start')
        return {
            logEvent = function(n, p) call('logEvent', n, p) end,
            setUserProperty = function(k, v) call('setUserProperty', k, v) end,
            setUserId = function(id) call('setUserId', id) end,
            setAnalyticsEnabled = function(on) call('setAnalyticsEnabled', on) end}
    end
    local tried = false
    -- notrack1213 (user 13/12: "apk và ipa … bỏ hoặc tắt tracking firebase đi, vì không còn làm với UV cũ đó nữa"): off. No
    -- jar is loaded, no shinobitrack:// URL is opened, M.track / M.onWalletPaid stay callable and do nothing. Set
    -- M.trackOff = false (and deploy the pack) to bring it back.
    if M.trackOff == nil then M.trackOff = true end
    local function native()
        if M.trackOff then return nil end
        if M.trackNative ~= nil or tried then return M.trackNative end
        tried = true
        if UE.Application.platform == UE.RuntimePlatform.IPhonePlayer then
            -- fb1212: the IPA's ShinobiFirebase dylib (Firebase Analytics 13.3) catches Application.OpenURL('shinobitrack://…')
            -- (event?n=&k=v, uid?v=, prop?n=&v=; all-digit values become numbers, a leading ' keeps a string). It also sets
            -- install_channel itself. Only IPAs that carry GoogleService-Info.plist have it; older ones send nothing.
            if not CS.System.IO.File.Exists(UE.Application.dataPath .. '/../GoogleService-Info.plist') then
                log('bridge none (ios)'); return nil
            end
            local function enc(s) return (tostring(s):gsub('[^%w%-%._~]', function(c) return string.format('%%%02X', c:byte()) end)) end
            local function open(u) UE.Application.OpenURL(u) end
            M.trackNative = {
                logEvent = function(n, p)
                    local q = {'n=' .. enc(n)}
                    for kv in tostring(p or ''):gmatch('[^|]+') do
                        local k, v = kv:match('^([^=]+)=(.*)$')
                        if k ~= nil then
                            if k == 'transaction_id' or k == 'currency' or k == 'method' then v = "'" .. v end
                            q[#q + 1] = enc(k) .. '=' .. enc(v)
                        end
                    end
                    open('shinobitrack://event?' .. table.concat(q, '&'))
                end,
                setUserProperty = function(k, v) open('shinobitrack://prop?n=' .. enc(k) .. '&v=' .. enc(v)) end,
                setUserId = function(id) open('shinobitrack://uid?v=' .. enc(id)) end,
                setAnalyticsEnabled = function(on) end}
            log('bridge ready (ios)')
            return M.trackNative
        end
        if UE.Application.platform ~= UE.RuntimePlatform.Android then return nil end
        local ok, b = pcall(jniBridge)
        if ok then M.trackNative = b else log('bridge ' .. tostring(b)) end
        log('bridge ' .. (M.trackNative ~= nil and 'ready' or 'none'))
        return M.trackNative
    end
    function M.track(name, params)
        local n = native(); if n == nil then return end
        local parts = {}
        for k, v in pairs(params or {}) do parts[#parts + 1] = k .. '=' .. (tostring(v):gsub('[|\r\n]', ' ')) end
        local ok, e = pcall(n.logEvent, name, table.concat(parts, '|'))
        log((ok and 'sent ' or 'failed ') .. name .. (ok and '' or ' ' .. tostring(e)))
    end
    local function once(key, name, params)
        if UE.PlayerPrefs.GetInt('shinobi.ua.' .. key, 0) ~= 0 then return end
        UE.PlayerPrefs.SetInt('shinobi.ua.' .. key, 1); UE.PlayerPrefs.Save()
        M.track(name, params)
    end
    local function start()
        if native() == nil then return false end
        local t = os.date('*t')
        local today = os.time({year = t.year, month = t.month, day = t.day, hour = 12}) // 86400
        local day0 = UE.PlayerPrefs.GetInt('shinobi.ua.day0', 0)
        if day0 == 0 then UE.PlayerPrefs.SetInt('shinobi.ua.day0', today); UE.PlayerPrefs.Save()
        elseif today == day0 + 1 then once('d1', 'd1_return', {}) end
        return true
    end

    -- purchase: W.refresh hands over /local-pay/wallet "paid" ({id, cents, paid_utc}); each order number is sent once.
    -- The first look on a device counts only orders of the last hour (a reinstall does not send old orders again).
    function M.onWalletPaid(list, jget)
        if list == nil or list.Count == 0 or native() == nil then return end
        local seen = UE.PlayerPrefs.GetString('shinobi.ua.paid', '')
        local fresh, nowUtc = seen == '', os.time()
        for i = 0, list.Count - 1 do
            local o = list[i]
            local id = tostring(jget(o, 'id') or '')
            if id ~= '' and not seen:find('|' .. id .. '|', 1, true) then
                seen = seen .. '|' .. id .. '|'
                local paidAt = tonumber(tostring(jget(o, 'paid_utc') or 0)) or 0
                if not fresh or nowUtc - paidAt < 3600 then
                    local v = string.format('%.2f', (tonumber(tostring(jget(o, 'cents') or 0)) or 0) / 100)
                    M.track('purchase', {transaction_id = id, value = v, currency = 'USD'})
                end
            end
        end
        if #seen > 1500 then seen = seen:sub(-1500):gsub('^[^|]*|', '|') end
        UE.PlayerPrefs.SetString('shinobi.ua.paid', seen == '' and '|' or seen); UE.PlayerPrefs.Save()
    end

    local function check(now)
        local p = CS.KH.RemoteModel.Instance.Player
        local gid = p ~= nil and tostring(p.Gid) or '0'
        if gid == '0' or gid == 'nil' then T.gid = nil; return end
        local level = tonumber(tostring(p.Level)) or 0
        if T.gid ~= gid then
            T.gid, T.level, T.newRole, T.calm = gid, level, false, nil
            pcall(function() T.newRole = CS.KH.RemoteModel.Instance.isFirstLogin == true end)
            local st = NARUTO_LOCAL_LOGIN
            local skip = st ~= nil and st.loginSkipDecision == true
            pcall(function() if st.lastZoneLoginResponse.player_info.skip_beginner_guide_flag == true then skip = true end end)
            if skip and T.newRole then once('tutorial', 'tutorial_complete', {method = 'skip'}) end
        end
        -- seen crossing 5, or a role made on this install already at 5+ (格斗高手 starts at 20); never a veteran's old role
        if level >= 5 and (T.newRole or (T.level ~= nil and T.level < 5)) then once('level5', 'level_5', {level = 5}) end
        T.level = level
        if T.newRole and UE.PlayerPrefs.GetInt('shinobi.ua.tutorial', 0) == 0 then
            local lobby, guide = false, true
            pcall(function()
                local bar = CS.KH.KHUIManager.LuaGetInstance():FindWindowBy('PlayerBarUI')
                lobby = bar ~= nil and bar.gameObject.activeInHierarchy
            end)
            pcall(function() guide = CS.KH.KHUtil.InNewUserGuide() or CS.KH.Plugins.NewUserGuidePlugin.IsGuideRunning end)
            if lobby and not guide then
                T.calm = T.calm or now
                if now - T.calm >= 10 then once('tutorial', 'tutorial_complete', {method = 'guide'}) end
            else T.calm = nil end
        end
    end
    local tick0 = M.tick
    M.tick = function(...)
        tick0(...)
        if T.started == nil then T.started = start() end
        if not T.started then return end
        local now = UE.Time.unscaledTime
        if now < (T.next or 0) then return end
        T.next = now + 1
        local ok, e = pcall(check, now)
        if not ok and T.warned ~= tostring(e) then T.warned = tostring(e); log('check ' .. tostring(e)) end
        -- QA: a file naruto-track-selftest.txt in the app's files folder sends the four events once (test=1)
        if not T.selftest then
            T.selftest = true
            local f = UE.Application.persistentDataPath .. '/naruto-track-selftest.txt'
            if CS.System.IO.File.Exists(f) then
                CS.System.IO.File.Delete(f)
                M.track('tutorial_complete', {method = 'test', test = 1}); M.track('level_5', {level = 5, test = 1})
                M.track('d1_return', {test = 1})
                M.track('purchase', {transaction_id = 'TEST-' .. os.time(), value = '4.99', currency = 'USD', test = 1})
            end
        end
    end
end

-- nd1213e (user 13/12, Nạp Đầu panel: "số 10000 nó hơi gần bên đây quá cho ra giửa đi"): in 首充 (FirstChargeAdvViewNew /
-- UIPayFirstChargeItem) a reward count is right-aligned at the cell's corner, so a long one ("100000" 铜币) runs left over
-- the cell before it. A count of 5+ digits there is centred under its cell instead (same height, pivot keeps its vertical
-- side). The check costs one string match per label; the view lookup is cached per label instance.
if not M.fcCountHooked and hooks.set then
    local ok2, e2 = pcall(function()
        local inner = hooks.set
        local inFc = {}
        local PVt = CS.UIWidget.Pivot
        local mid = {[PVt.Right] = PVt.Center, [PVt.BottomRight] = PVt.Bottom, [PVt.TopRight] = PVt.Top,
            [PVt.Left] = PVt.Center, [PVt.BottomLeft] = PVt.Bottom, [PVt.TopLeft] = PVt.Top}
        local function firstCharge(label)
            local id = label:GetInstanceID()
            local v = inFc[id]
            if v == nil then
                v = false
                local t = label.transform.parent
                for _ = 1, 12 do
                    if t == nil then break end
                    if find(t.name, 'FirstChargeAdvViewNew', 1, true) then v = true; break end
                    t = t.parent
                end
                inFc[id] = v
            end
            return v
        end
        local function centre(label)
            local p = label.transform.parent
            if p == nil then return end
            -- the cell = the widest sprite among the label's siblings (and the parent itself)
            local best, bw = nil, 0
            local own = p:GetComponent(typeof(CS.UISprite))
            if own ~= nil then best, bw = own, own.width end
            for i = 0, p.childCount - 1 do
                local sp = p:GetChild(i):GetComponent(typeof(CS.UISprite))
                if sp ~= nil and sp.width > bw then best, bw = sp, sp.width end
            end
            if best == nil then return end
            local c = best.worldCorners
            local a, b = p:InverseTransformPoint(c[0]).x, p:InverseTransformPoint(c[2]).x
            local np = mid[label.rawPivot]
            if np ~= nil then label.rawPivot = np end
            if label.rawPivot ~= PVt.Center and label.rawPivot ~= PVt.Bottom and label.rawPivot ~= PVt.Top then return end
            pcall(function() label.alignment = CS.NGUIText.Alignment.Center end)
            local lp = label.transform.localPosition
            label.transform.localPosition = UE.Vector3((a + b) / 2, lp.y, lp.z)
            -- a 6+ digit count ("100000") is a little wider than the cell: shrunk to the cell's width, never wider
            pcall(function()
                label.overflowMethod = CS.UILabel.Overflow.ShrinkContent
                label.width = math.max(math.floor(math.abs(b - a)) - 4, 8)
            end)
        end
        local mine = CS.ILRuntime.ILBridge(function(args)
            local label, v = args[0], args[1]
            if type(v) == 'string' and #v >= 5 and #v <= 9 and not find(v, '%D') then
                pcall(function() if firstCharge(label) then centre(label) end end)
            end
            return inner:DoHook(label, v)
        end)
        hooks.set = mine
        L._set_text_1x200 = mine
        M.fcCountHooked = true
    end)
    if not ok2 then UE.Debug.Log('NarutoLang fcCount hook ' .. tostring(e2)) end
end

-- cn1221: the Chinese pack translates nothing but its own few entries (RMB prices -> "¥N" for the "$" wallet, a couple
-- of hidden Tencent-only tabs). main.lua's translate() still turns "2.1万" into "21K" for every active pack: cn keeps the
-- game's 万 / 亿 (M.num left empty, so the amount comes through M.adj, which gives the Chinese back unchanged).
if M.zhArt then
    pcall(function() if getmetatable(M.num) == nil then setmetatable(M.num, {__newindex = function() end}) end end)
    local adjCn = M.adj
    function M.adj(label, zh, tr)
        if type(zh) == 'string' and (string.match(zh, '^%d+%.?%d*万$') or string.match(zh, '^%d+%.?%d*亿$')) then return zh end
        return adjCn(label, zh, tr)
    end
end

-- langback1221 (user 21/12: "khi lở bấm vào phần ngôn ngữ không có nút quay về"): Settings > 语言 put the language
-- buttons over the icon grid, and only tapping the current language ("> …") brought the grid back. A Back button now
-- stands where the 重新登录 / 二级密码 row is (that row is hidden while the languages show, and comes back with the grid).
do
    local BACK = {cn = '返回', zh = '返回', en = 'Back', vi = 'Quay lại', ja = '戻る', ko = '뒤로', th = 'กลับ',
        id = 'Kembali', pt = 'Voltar', ms = 'Kembali'}
    local settingsB = M.settings
    M.settings = function(v, ...)
        local r = settingsB(v, ...)
        pcall(function()
            local grid = v.grid.transform
            local cell = grid:Find('LocalLanguage')
            if cell == nil or cell:Find('NarutoLangBackHook') ~= nil then return end
            local mark = UE.GameObject('NarutoLangBackHook'); mark.transform:SetParent(cell, false)
            local base = v.BaseSettingObj.transform
            local gold = base:Find('SpriteReLogin')
            local list = grid.parent.gameObject
            local arrows = v.fanyeRight.transform.parent.gameObject
            local fontOf = gold:GetComponentInChildren(typeof(CS.UILabel), true)
            local back, hidden = nil, {}
            local function cleanup()
                if back ~= nil then pcall(function() UE.Object.Destroy(back) end); back = nil end
                for _, g in ipairs(hidden) do pcall(function() g:SetActive(true) end) end
                hidden = {}
            end
            local function goBack()
                for i = base.childCount - 1, 0, -1 do
                    local c = base:GetChild(i)
                    if find(c.name, '^LocalLanguage_') then pcall(function() UE.Object.Destroy(c.gameObject) end) end
                end
                cleanup()
                list:SetActive(true); arrows:SetActive(true)
            end
            CS.EventDelegate.Add(cell:GetComponent(typeof(CS.UIButton)).onClick, CS.EventDelegate.Callback(function()
                pcall(function()
                    cleanup()
                    local gy, xs = gold.localPosition.y, {}
                    for i = 0, base.childCount - 1 do
                        local c = base:GetChild(i)
                        if c.gameObject.activeSelf and not find(c.name, '^LocalLanguage') and c.gameObject ~= list
                            and math.abs(c.localPosition.y - gy) < 30 and c:GetComponent(typeof(UE.BoxCollider)) ~= nil then
                            xs[#xs + 1] = c.localPosition.x
                            hidden[#hidden + 1] = c.gameObject
                        end
                    end
                    local x = 0
                    if #xs > 0 then local s = 0; for _, a in ipairs(xs) do s = s + a end; x = s / #xs end
                    for _, g in ipairs(hidden) do g:SetActive(false) end
                    local b = UE.Object.Instantiate(gold.gameObject)
                    b.name = 'NarutoLangBack'; b.transform:SetParent(base, false); b:SetActive(true)
                    b.transform.localScale = UE.Vector3(0.8, 0.8, 1)
                    b.transform.localPosition = UE.Vector3(x, gy, 0)
                    local inside = b:GetComponentsInChildren(typeof(CS.UILabel), true)
                    for j = 0, inside.Length - 1 do UE.Object.Destroy(inside[j].gameObject) end
                    local sps = b:GetComponentsInChildren(typeof(CS.UISprite), true)
                    for j = 0, sps.Length - 1 do -- (the 二级密码-style lock icon, if the copy has one)
                        if sps[j].gameObject ~= b and find(string.lower(tostring(sps[j].spriteName)), 'suo') then sps[j].gameObject:SetActive(false) end
                    end
                    local go = UE.Object.Instantiate(fontOf.gameObject)
                    go.name = 'NarutoText'; go.transform:SetParent(b.transform, false); go:SetActive(true)
                    local l = go:GetComponent(typeof(CS.UILabel))
                    l:SetAnchor(nil)
                    l.pivot = CS.UIWidget.Pivot.Center; l.alignment = CS.NGUIText.Alignment.Center
                    l.overflowMethod = CS.UILabel.Overflow.ShrinkContent; l.width = 240; l.depth = 40
                    go.transform.localPosition = UE.Vector3.zero; go.transform.localScale = UE.Vector3.one
                    l.mText = BACK[M.code] or BACK.en; l:MarkAsChanged()
                    CS.EventDelegate.Set(b:GetComponent(typeof(CS.UIButton)).onClick, CS.EventDelegate.Callback(goBack))
                    back = b
                    -- (tapping the current language closes the list in local-lang.lua: the Back button goes with it)
                    local cur = base:Find('LocalLanguage_' .. tostring(M.code))
                    if cur ~= nil then
                        CS.EventDelegate.Add(cur:GetComponent(typeof(CS.UIButton)).onClick, CS.EventDelegate.Callback(cleanup))
                    end
                end)
            end))
        end)
        return r
    end
end

-- cnprice1221 (user 21/12: "tiếng trung quốc các phần tệ chưa chuyển sang $ và giảm giá"): the cn pack translates almost
-- nothing, so a game text with Chinese around an RMB amount ("累计充值50元后可888金币解锁", a template whose other argument
-- 金币 the cn pack has no entry for) kept its 元. For cn every shown text with Chinese has its "N元" / "¥N" / "￥N" turned
-- into the "$" price as the translations do (W.money; a short buy / activate text gets the sale price, as M.adj).
-- Texts without Chinese ("98元", "¥25") keep the wallet's own path (W.setText: sale price + struck list price).
if M.zhArt and M.wallet and M.wallet.setText ~= nil and M.wallet.setText ~= M.cnSetText then
    local W = M.wallet
    local YEN, FYEN = '\194\165', '\239\191\165'
    local NOT = {}
    for ch in string.gmatch('宝宵素气旦帅首老年月件器神婴始祖朝代勋', '[\228-\233][\128-\191][\128-\191]') do NOT[ch] = true end
    function M.cnMoney(v)
        if type(v) ~= 'string' or #v > 2000 or not find(v, '[\228-\233]') then return v end
        local s = v
        if find(s, '\229\133\131', 1, true) then -- 元
            s = gsub(s, '(%d+%.?%d*)%s*\229\133\131()', function(n, at)
                if NOT[sub(v, at, at + 2)] then return nil end
                return YEN .. n
            end)
        end
        if not (find(s, YEN, 1, true) or find(s, FYEN, 1, true)) then return v end
        if not find(s, '[\228-\233]') then return v end
        if (W.sale or 0) > 0 and #s <= 60 and not find(s, '次', 1, true)
            and (find(s, '购买', 1, true) or find(s, '激活', 1, true) or find(s, '直购', 1, true)) and W.salePure then
            for _, y in ipairs({YEN, FYEN}) do
                s = gsub(s, y .. '%s*(%d+%.?%d*)', function(n)
                    local sold = W.salePure(YEN .. n)
                    return sold and W.fmt(sold.cents) or nil
                end)
            end
        end
        return W.money(s, find(s, '原价', 1, true) ~= nil)
    end
    local setTextCn = W.setText
    M.cnSetText = function(args, inner)
        if M.active and M.zhArt then
            pcall(function() local v = args[1]; local s = M.cnMoney(v); if s ~= v then args[1] = s end end)
        end
        return setTextCn(args, inner)
    end
    W.setText = M.cnSetText
end

-- ioscn1221 (user 21/12, iPhone 简体中文: the login screen's 设置 / 静音 / 公告 had no caption and the account dialog was
-- blank). ios.lua puts the text-erased LoginAtlas textures in for every language but zh (the others draw text-sprite
-- captions over them; cn keeps the Chinese art, M.zhArt, so draws none): on iOS cn the two LoginAtlas take the game's
-- own Chinese textures instead (pack files ui-loginatlas-90-zh / -c3-zh, from localization/ui-art/cn; 0x90 = the atlas
-- with icon-huodonggonggao-80+80). And the dialog labels (MsgBox_1, the account dialog) have no font on iPhone (the
-- other languages give them the pack's iOS font; cn's font is the game's): a label with neither font takes the game's
-- dynamic font (FZYHJW_0, the one the other login labels use). Checked from M.tick, labels once a second.
if M.zhArt and UE.Application.platform == UE.RuntimePlatform.IPhonePlayer and not M.iosCnTick then
    local tickC, nextC, nextF = M.tick, 0, 0
    local IOSCN = {}
    local function atlases()
        if UE.GameObject.Find('UI Root/UpdateFileView') == nil and not IOSCN.once then return end
        IOSCN.once = nil
        local A = UE.Resources.FindObjectsOfTypeAll(typeof(CS.UIAtlas))
        for i = 0, A.Length - 1 do
            local a = A[i]
            if a.name == 'LoginAtlas' then
                local m = a.spriteMaterial
                local name = a:GetSprite('icon-huodonggonggao-80+80') ~= nil and 'ui-loginatlas-90-zh' or 'ui-loginatlas-c3-zh'
                local t = M.artTex and M.artTex(name)
                if m ~= nil and t ~= nil and m.mainTexture ~= t then
                    m.mainTexture = t
                    pcall(UE.Debug.Log, 'NarutoLang ioscn atlas ' .. name)
                end
            end
        end
    end
    local function fonts()
        local ls = UE.Object.FindObjectsOfType(typeof(CS.UILabel))
        local f, empty = IOSCN.font, nil
        for i = 0, ls.Length - 1 do
            local l = ls[i]
            local t = l.trueTypeFont
            if t ~= nil then
                if f == nil and t.name == 'FZYHJW_0' then f = t end
            elseif l.bitmapFont == nil then
                empty = empty or {}
                empty[#empty + 1] = l
            end
        end
        if f == nil then
            for i = 0, ls.Length - 1 do local t = ls[i].trueTypeFont; if t ~= nil then f = t; break end end
        end
        IOSCN.font = f
        if f == nil or empty == nil then return end
        for _, l in ipairs(empty) do pcall(function() l.trueTypeFont = f end) end
    end
    M.iosCnTick = function(...)
        local now = UE.Time.unscaledTime
        if now >= nextC then
            nextC = now + 0.5
            pcall(atlases)
            if now >= nextF then nextF = now + 1; pcall(fonts) end
        end
        return tickC(...)
    end
    IOSCN.once = true
    M.tick = M.iosCnTick
end

-- loa1224 (user 24/12: players say the 广播 line on the lobby "không tự tắt, nó gây spam"): RichBroadcastRoller.SetContent
-- rolls a channel-800 line for extraParam3 seconds (ChatItem.show_time, 10-60 from our server), and at 2,700 lines a day
-- the next line comes before the last one ends, so the bar never left the screen. A player's line now rolls 8 s at most
-- (the client still finishes the pass of the text), and one that waited over 20 s behind others is skipped. System lines
-- (sender id 0 = the admin's marquee) keep their time. The chat's 广播 tab still lists every line.
if not M.loa then
    M.loa = {show = 8, wait = 20, born = {}, capped = 0, skipped = 0}
    local Q = M.loa
    function Q.player(m)
        if m == nil or m.ChannelType ~= 800 then return false end
        local u = m.UserInfo
        return u ~= nil and tostring(u.player_id):gsub('%D', '') ~= '0'
    end
    local ok, e = pcall(function()
        local P, R, T = CS.BroadcastRollerThreadPanel, CS.RichBroadcastRoller, CS.KH.RollMessageThread
        xlua.private_accessible(P); xlua.private_accessible(R); xlua.private_accessible(CS.BroadcastRoller); xlua.private_accessible(T)
        local now = function() return UE.Time.realtimeSinceStartup end
        local function purge(panel)
            local q = panel.thread.Queue
            for _ = 1, 200 do
                if q.Count == 0 then break end
                local en = q:Peek()
                local at = en ~= nil and Q.born[en]
                if not at or now() - at <= Q.wait or not Q.player(en.Message) then break end
                q:Dequeue(); Q.born[en] = nil; Q.skipped = Q.skipped + 1
            end
            for k, at in pairs(Q.born) do if now() - at > 600 then Q.born[k] = nil end end
        end
        hooks.loaPush = CS.ILRuntime.ILBridge(function(args)
            local th, en = args[0], args[1]
            pcall(function() if Q.player(en.Message) then Q.born[en] = now() end end)
            T._PushMessage_1x71 = nil
            local ok2, e2 = pcall(function() th:PushMessage(en) end)
            T._PushMessage_1x71 = hooks.loaPush
            if not ok2 then error(e2, 0) end
        end)
        hooks.loaSet = CS.ILRuntime.ILBridge(function(args)
            local r, m = args[0], args[1]
            pcall(function()
                if Q.player(m) and m.extraParam3 > Q.show then m.extraParam3 = Q.show; Q.capped = Q.capped + 1 end
            end)
            R._SetContent_1x218 = nil
            local ok2, e2 = pcall(function() r:SetContent(m) end)
            R._SetContent_1x218 = hooks.loaSet
            if not ok2 then error(e2, 0) end
        end)
        for name, f in pairs({RollFinish = '_RollFinish_x', OnRollEndAnimationFinished = '_OnRollEndAnimationFinished_x'}) do
            local h
            h = CS.ILRuntime.ILBridge(function(args)
                local p = args[0]
                local ok1, e1 = pcall(purge, p)
                if not ok1 and not Q.err then Q.err = true; warn('loa purge', e1) end
                P[f] = nil
                local ok2, e2 = pcall(function() p[name](p) end)
                P[f] = h
                if not ok2 then error(e2, 0) end
            end)
            hooks['loa' .. name] = h
            P[f] = h
        end
        T._PushMessage_1x71 = hooks.loaPush
        R._SetContent_1x218 = hooks.loaSet
    end)
    if not ok then warn('loa hooks', e) else pcall(UE.Debug.Log, 'NarutoLang loa1224 on') end
end
-- dshop1222 (PROTOTYPE, local test only): the Phiếu shop tabs ("$" until 23/12) (server DollarShop, tree shop type 9, act ids 9101…) are drawn by
-- the act-1038 Lua shop. Its prefabs carry a fixed ShopId (Act_1038_02 = 103802 …) and one instance per prefab path
-- (ShoppingModel.InstsDict); the shop reads ShoppingModel.actDetail[ShopId]. A "$" tab sets the instance's ShopId to the
-- selected tab (ShoppingModel.curShopId) before the shop reads it; any other tab gets the prefab's own id back.
M.dshopWrapped = M.dshopWrapped or setmetatable({}, {__mode = 'k'})
local function dshopLog(s) -- errors only on a player's phone; M.dshopDebug = true for the rest
    s = tostring(s)
    if M.dshopDebug or s:find('error', 1, true) then pcall(CS.UnityEngine.Debug.Log, 'DShop ' .. s) end
end
M.dshopLog = dshopLog
-- wrap a ClassFactory class's __Class (every New) so `after(this, prot, priv)` runs on each new instance; idempotent.
local function dshopWrap(cls, after)
    if type(cls) ~= 'table' then return end
    local cur = rawget(cls, '__Class')
    if type(cur) ~= 'function' or M.dshopWrapped[cur] then return end
    local w = function(...)
        local this, prot, priv = cur(...)
        dshopLog('new ' .. tostring(rawget(cls, 'Name')) .. ' init=' .. type(this and this.OnInitData))
        local ok, e = pcall(after, this, prot, priv)
        if not ok then dshopLog('patch error ' .. tostring(e)) end
        return this, prot, priv
    end
    M.dshopWrapped[w] = true
    rawset(cls, '__Class', w)
    dshopLog('wrapped ' .. tostring(rawget(cls, 'Name')))
end
local function dshopScroll(this, prot, priv)
    local upd = this.UpdateItem
    this.UpdateItem = function(index, data, ...)
        local res = upd(index, data, ...)
        if data and M.dshopIs(data.shopID) then pcall(function() prot.CountDown:SetActive(false) end) end
        -- "移动光圈：雷影": the card's red badge already names the kind, the title keeps the name only (it did not fit)
        if data and M.dshopIs(data.shopID) then pcall(function()
            local d = tostring(data.goods_desc)
            for _, k in ipairs({'移动光圈：', '胜负已分：', '胜利：', '决斗幕布：', '主场景：', '结算装扮：', '个人信息：'}) do
                if d:sub(1, #k) == k then
                    local lb = prot.TypeNameLb
                    local n = lb.text:gsub('：', ':'):match('^[^:]-:%s*(.+)$')
                    if n then lb.text = n end
                end
            end
        end) end
        local okA, eA = pcall(M.dshopSkinCard, prot, data)
        if okA then okA, eA = pcall(M.dshopKindCard, prot, data) end
        if not okA and not M.dshopSkinErr then M.dshopSkinErr = true; M.dshopLog('skin card error ' .. tostring(eA)) end
        return res
    end
end
local DSHOP_CLASSES = {Act_1038_Main = function(...) return M.dshopPatch(...) end, Act_1038_ScrollItem = dshopScroll}
-- the classes load with the shop (require): a class loaded before this file is wrapped on the next frame (M.tick), one
-- loaded later as soon as its file assigns __Class (ClassFactory.Register → __newindex).
-- ClassFactory may not exist yet when this file runs: hook Register as soon as it does (load, then every frame).
function M.dshopHookCF()
    if M.dshopCF then return end
    local ok, e = pcall(function()
        local CF = rawget(_G, 'ClassFactory')
        if CF == nil then return end
        M.dshopCF = true
        local reg = CF.Register
        CF.Register = function(cls)
            local r = reg(cls)
            local after = cls and DSHOP_CLASSES[cls.Name]
            if after then
                local mt = getmetatable(r)
                setmetatable(r, {__index = mt and mt.__index, __newindex = function(t, k, v)
                    rawset(t, k, v)
                    if k == '__Class' then dshopWrap(t, after) end
                end})
            end
            return r
        end
        dshopLog('hooked ClassFactory.Register')
    end)
    if not ok then M.dshopCF = true; dshopLog('hook error ' .. tostring(e)) end
end
M.dshopHookCF()
if M.tick then
    local tickD, nextD = M.tick, 0
    M.tick = function(...)
        if not M.dshopCF then M.dshopHookCF() end
        local now = CS.UnityEngine.Time.realtimeSinceStartup
        if now < nextD then return tickD(...) end
        nextD = now + 1 -- (perf1224: only for a class loaded before this file; a later one is wrapped by the Register hook)
        for name, after in pairs(DSHOP_CLASSES) do
            local okC, cls = pcall(function() return rawget(_G, name) or _ENV[name] end)
            if not okC then cls = nil end
            if cls ~= nil then dshopWrap(cls, after) end
        end
        return tickD(...)
    end
end
M.DSHOP_MIN, M.DSHOP_MAX = 9100, 9199
function M.dshopIs(id) id = tonumber(id) or 0; return id >= M.DSHOP_MIN and id <= M.DSHOP_MAX end
-- the instance's ShopId for the selected tab (true when it is a "$" tab)
function M.dshopSelect(prot)
    local shop = prot.gameObject:GetComponent('UIShopBaseLuaWrapper')
    if shop == nil then return false end
    local model = CS.KH.KHPluginManager.Instance:GetModel('Shopping')
    prot.dshopBase = prot.dshopBase or (not M.dshopIs(shop.ShopId) and shop.ShopId) or nil
    local cur = model and model.curShopId
    if M.dshopIs(cur) then
        if shop.ShopId ~= cur then shop.ShopId = cur end
        return true
    elseif prot.dshopBase and shop.ShopId ~= prot.dshopBase then
        shop.ShopId = prot.dshopBase
    end
    return false
end
-- 23/12: pictures of the 时装 (109) goods. The 1038 card asks the CDN for CommonShowUrl .. cdn_url only when its shop id is 1038xx
-- (LuaShopScrollItemBase.makeResPath), so a 91xx tab had none, and the CDN has just 47 of the 82 skins. The client's own portrait
-- of every skin (GetAvatarResPath → Common/Portrait_3x2/<ninja>_<n>_Portrait, 692x880) is drawn instead, in the card and the preview.
M.DSHOP_CARD = {900, 1145, 0, -230}  -- width, height, x, y of the card picture (the face)
M.DSHOP_BIG = {566, 720, 0, 18}      -- the same for the preview
function M.dshopPortrait(tex, id, box, still)
    local base = M.dshopTexBase or setmetatable({}, {__mode = 'k'}); M.dshopTexBase = base
    if base[tex] == nil then base[tex] = tex.transform.localPosition end
    local path = CS.KH.VGeneralTableConfig.getInstance():GetAvatarResPath(id)
    if path == nil or path == '' then return end
    tex.mainTexture = nil
    CS.KH.KHResource.LoadRes(path, CS.KH.KHUtilForLua.LuaLoadResCallbackMaker(function(url, obj)
        if obj == nil or tex == nil or tex:Equals(nil) or not still() then return end
        tex.mainTexture = obj
        tex.gameObject:SetActive(true)
        tex.width, tex.height = box[1], box[2]
        local p = base[tex]
        tex.transform.localPosition = CS.UnityEngine.Vector3(p.x + box[3], p.y + box[4], p.z)
    end, nil))
end
function M.dshopTexReset(tex) -- an ordinary 1038 shop gets the picture's own place back (its size is reset by its own load)
    local p = M.dshopTexBase and M.dshopTexBase[tex]
    if p and tex.transform.localPosition ~= p then tex.transform.localPosition = p end
end
function M.dshopSkinCard(prot, data)
    local mine = data ~= nil and M.dshopIs(data.shopID) and data.type == 109
    local id = mine and data.goods_item.id or nil
    prot.dshopSkin = id
    if mine then M.dshopPortrait(prot.SkinTex, id, M.DSHOP_CARD, function() return prot.dshopSkin == id end)
    elseif M.dshopTexBase and prot.SkinTex then M.dshopTexReset(prot.SkinTex) end
end
function M.dshopSkinBig(prot, data)
    local shop = prot.gameObject:GetComponent('UIShopBaseLuaWrapper')
    local t = prot.gameObject.transform:Find('Container/CenterBottom/PanelContainer/Container/ContainerLeft/Panel/NguiClip/AvatarRecommendShopSwitch/AvatarSkin/Con/Hole/Ninja/Ninja')
    local tex = t and t:GetComponent('UITexture')
    if tex == nil then return end
    local mine = data ~= nil and shop ~= nil and M.dshopIs(shop.ShopId) and data.type == 109
    local id = mine and data.goods_item.id or nil
    prot.dshopSkin = id
    if mine then M.dshopPortrait(tex, id, M.DSHOP_BIG, function() return prot.dshopSkin == id end) else M.dshopTexReset(tex) end
end
-- 个性名片: the preview's sprite uses PersonalityCardBigAtlas (cards up to 61000034); newer cards are in PersonalityCardBigAtlas2
M.DSHOP_CARD_ATLAS = 'AtlasNB/Static/Res/UI/PersonalityCard/PersonalityCardBigAtlas'
function M.dshopNameCard(prot, data)
    local shop = prot.gameObject:GetComponent('UIShopBaseLuaWrapper')
    if data == nil or shop == nil or not M.dshopIs(shop.ShopId) or data.type ~= 6 then return end
    local c = prot.gameObject.transform:Find('Container/CenterBottom/PanelContainer/Container/ContainerLeft/Panel/NguiClip/AvatarRecommendShopSwitch/SelfdomCard/cardInfo')
    local t = c and c:Find('ImgSpr')
    local sp = t and t:GetComponent('UISprite')
    if sp == nil then return end
    local id = data.goods_item.id
    prot.dshopCard = id
    local want = M.DSHOP_CARD_ATLAS .. (id >= 61000035 and '2' or '')
    if not (sp.atlas ~= nil and sp.atlas.name == want:match('[^/]+$')) then
        CS.KH.KHResource.LoadRes(want, CS.KH.KHUtilForLua.LuaLoadResCallbackMaker(function(url, obj)
            if obj == nil or sp:Equals(nil) or prot.dshopCard ~= id then return end
            sp.atlas = obj:GetComponent('UIAtlas')
            sp.spriteName = tostring(id)
        end, nil))
    end
    local h = c:GetComponentInChildren(typeof(CS.KH.NewHeadItem), true)
    if h ~= nil then
        h:InitHeadItem(CS.KH.RemoteModel.Instance.Player:InUseNewHeadData(), nil)
        h:SetPictureFrameByID(CS.KH.RemoteModel.Instance.Player.PictureFrameID, 0.8, true, nil)
    end
end
-- the preview's background follows the lobby's 装扮大厅 (AvatarHallView): 时装 = the ink landscape, 奥义 = the picture fills the frame
-- on black, 名片 = the card's own picture stretched and dimmed. 替身 already has the hall's red one; the other kinds draw their own scene.
M.DSHOP_LEFT = 'Container/CenterBottom/PanelContainer/Container/ContainerLeft/'
M.DSHOP_BG = {
    [109] = {atlas = 'AtlasNB/Static/Res/UI/AvatarHall/MainViews/AvatarHallViewAtlas2', sprite = 'Bg', w = 1540, h = 500, c = 1, x = 165}, -- x: the figure stands in the middle of the painting,
    [110] = {w = 1496, h = 640, c = 0},
    [6] = {w = 1684, h = 500, c = 0.7},
}
function M.dshopBackdrop(prot, data)
    local root = prot.gameObject.transform
    local t = root:Find(M.DSHOP_LEFT .. 'Tishen_Sprite')
    local sp = t and t:GetComponent('UISprite')
    if sp == nil then return end
    local V, C = CS.UnityEngine.Vector3, CS.UnityEngine.Color
    local shop = prot.gameObject:GetComponent('UIShopBaseLuaWrapper')
    local cfg = data ~= nil and shop ~= nil and M.dshopIs(shop.ShopId) and M.DSHOP_BG[data.type] or nil
    local b = prot.dshopBg
    if b == nil then
        if cfg == nil then return end
        b = {atlas = sp.atlas, sprite = sp.spriteName, w = sp.width, h = sp.height, color = sp.color, pos = t.localPosition}
        prot.dshopBg = b
    end
    local function put(atlas, name, w, h, color)
        sp.atlas = atlas; sp.spriteName = name; sp.color = color; sp.width = w; sp.height = h
    end
    local token = {}
    prot.dshopBgToken = token
    if cfg == nil then
        put(b.atlas, b.sprite, b.w, b.h, b.color)
        t.localPosition = b.pos
    else
        local wp
        t.localPosition = V(b.pos.x + (cfg.x or 0), b.pos.y, b.pos.z)
        wp = t.position
        t.position = V(wp.x, 0, wp.z) -- the middle of the frame
        local col = C(cfg.c, cfg.c, cfg.c, 1)
        local path, name = cfg.atlas, cfg.sprite
        if data.type == 6 then
            name = tostring(data.goods_item.id)
            path = M.DSHOP_CARD_ATLAS .. (data.goods_item.id >= 61000035 and '2' or '')
        end
        if path == nil then put(b.atlas, b.sprite, cfg.w, cfg.h, col)
        else
            CS.KH.KHResource.LoadRes(path, CS.KH.KHUtilForLua.LuaLoadResCallbackMaker(function(url, obj)
                if obj == nil or sp:Equals(nil) or prot.dshopBgToken ~= token then return end
                put(obj:GetComponent('UIAtlas'), name, cfg.w, cfg.h, col)
            end, nil))
        end
    end
    -- 奥义: the loader makes the 568x320 picture pixel perfect, so its parent is scaled (height 500 = the frame)
    local a = root:Find(M.DSHOP_LEFT .. 'Panel/NguiClip/AvatarRecommendShopSwitch/Aoyi/Con/Hole/Aoyi')
    if a then
        if prot.dshopAoyi == nil then prot.dshopAoyi = {a.localPosition, a.localScale} end
        if cfg ~= nil and data.type == 110 then
            a.localScale = V(1.5625, 1.5625, 1)
            local wp = a.position
            a.position = V(wp.x, 0, wp.z)
        else a.localPosition = prot.dshopAoyi[1]; a.localScale = prot.dshopAoyi[2] end
    end
end
-- the later kinds. 决斗幕布: the shop prefab's preview has nothing for it (a bare red disc) and its card picture is tiny: the curtain's
-- own picture (texture_url, 1496x484) fills the frame and the card one is scaled to the card. 待机姿势: the painting stopped short of the
-- frame's top and the price bar covered the feet, so the scene moves up. 主场景: "+0 +0 +0" of a scene without attributes is hidden.
M.DSHOP_CURTAIN = 1546 -- width at the frame's height
M.DSHOP_ROW3 = {s = 0.84, x = -74}
function M.dshopKinds(prot, data)
    local V = CS.UnityEngine.Vector3
    local shop = prot.gameObject:GetComponent('UIShopBaseLuaWrapper')
    local kind = data ~= nil and shop ~= nil and M.dshopIs(shop.ShopId) and data.type or 0
    local left = prot.gameObject.transform:Find((M.DSHOP_LEFT:gsub('/$', '')))
    if left == nil then return end
    local tex = prot.dshopCurtain
    if kind == 3 then
        if tex == nil then
            local go = CS.UnityEngine.GameObject('DshopCurtain')
            go.layer = left.gameObject.layer
            go.transform:SetParent(left, false)
            tex = go:AddComponent(typeof(CS.UITexture))
            tex.depth = 6 -- just above the red disc (Tishen_Sprite, 5)
            local at = left:Find('Tishen_Sprite')
            go.transform.localPosition = at.localPosition
            local p = go.transform.position
            go.transform.position = V(p.x, 0, p.z)
            prot.dshopCurtain = tex
        end
        local id = data.goods_item.id
        prot.dshopCurtainId = id
        local conf = KHDataManager.CONFIG:GetBattleCurtain(id)
        if conf ~= nil then
            CS.KH.KHResource.LoadRes(conf.texture_url, CS.KH.KHUtilForLua.LuaLoadResCallbackMaker(function(url, obj)
                if obj == nil or tex:Equals(nil) or prot.dshopCurtainId ~= id then return end
                tex.mainTexture = obj
                tex.width = M.DSHOP_CURTAIN
                tex.height = math.floor(M.DSHOP_CURTAIN * obj.height / obj.width + 0.5)
                tex.gameObject:SetActive(true)
            end, nil))
        end
    elseif tex ~= nil then
        prot.dshopCurtainId = nil
        tex.gameObject:SetActive(false)
    end
    local idle = left:Find('Panel/NguiClip/AvatarRecommendShopSwitch/IdleGesture')
    if idle then
        local bg = idle:Find('BG/BgSprite (1)')
        prot.dshopIdle = prot.dshopIdle or {idle.localPosition, bg and bg.localScale}
        local p = prot.dshopIdle[1]
        idle.localPosition = V(p.x, p.y + (kind == 118 and 22 or 0), p.z)
        if bg then bg.localScale = kind == 118 and V(1.12, 1.12, 1) or prot.dshopIdle[2] end
    end
    -- 24/12: the preview of a scene whose picture is a small file (M.dshopCardSync scales it as its card)
    local scene = left:Find('Panel/NguiClip/AvatarRecommendShopSwitch/MainScene/Con/Hole/Ninja/Ninja')
    M.dshopScene = kind == 91 and scene or nil
    if kind ~= 91 and scene and scene.localScale.x ~= 1 then scene.localScale = V(1, 1, 1) end
    -- a scene with attributes has three of them: they ran over 查看详情, so the row drops its caption and is a little smaller
    for i = 1, 2 do
        local g = prot.AttributeItem[i]
        if g ~= nil and not g:Equals(nil) then
            local m = kind == 91
            g.transform.localScale = m and V(M.DSHOP_ROW3.s, M.DSHOP_ROW3.s, 1) or V(1, 1, 1)
            local cap = g.transform:Find('LeftLabelLb')
            if cap then cap.gameObject:SetActive(not m) end
            if m then local p = g.transform.localPosition; g.transform.localPosition = V(p.x + M.DSHOP_ROW3.x, p.y, p.z) end
        end
    end
    if kind == 91 then
        local zero = true
        for i = 1, 6 do local lb = prot.AttrLb[i]; if lb and tostring(lb.text):find('[1-9]') then zero = false end end
        if zero then for i = 1, 2 do if prot.AttributeItem[i] then ActLib.NGUIUtil.SetActive(prot.AttributeItem[i], false) end end end
    end
end
M.DSHOP_CURTAIN_CARD = 3.1
-- the card's own load sets the picture's size / scale again after UpdateItem (the first time a tab opens), so the size is kept by
-- M.dshopCardSync. Some 主场景 card pictures are small files (481x149 beside 1817x612): they fill the card like the others.
M.DSHOP_SCENE_CARD = {1818, 612}
M.dshopCards = setmetatable({}, {__mode = 'k'}) -- card -> kind
local function sceneScale(x) -- 1 for a full picture, nil while there is none
    if x == nil or x.mainTexture == nil or x.width <= 0 or x.height <= 0 then return nil end
    -- 木叶重建: the only scene whose picture exists on the CDN just as a 481x149 thumbnail (blurred when it fills the frame). The pack
    -- carries the hall's own scene drawn at the others' size (localization/ui-art/all/ui-scene-60300006.png, JPEG data).
    local id = x.mainTexture.width < 1000 and string.match(tostring(x.mainTexture.name), '(%d+)_share_MainScene_Shop')
    local own = id == '60300006' and M.artTex and M.artTex('ui-scene-' .. id)
    if own and not own:Equals(nil) then
        x.mainTexture = own
        x.width, x.height = own.width, own.height
        return 1
    end
    return x.width < 1000 and math.max(M.DSHOP_SCENE_CARD[1] / x.width, M.DSHOP_SCENE_CARD[2] / x.height) or 1
end
-- 待机姿势 cards (24/12): the sprites have canvases of 46 to 186 pixels around a figure 100 high, and the card stretched each to a fixed
-- square: some figures were a few pixels small. All are drawn from their own canvas at one scale (the figure fills the card).
M.DSHOP_IDLE_CARD = 1.25
local function idleCard(sp)
    local d = sp:GetAtlasSprite()
    if d == nil then return end
    local w = math.floor((d.width + d.paddingLeft + d.paddingRight) * M.DSHOP_IDLE_CARD + 0.5)
    local h = math.floor((d.height + d.paddingTop + d.paddingBottom) * M.DSHOP_IDLE_CARD + 0.5)
    local free = CS.UIWidget.AspectRatioSource.Free -- (the prefab keeps it square: it squeezed the figures)
    if sp.keepAspectRatio ~= free then sp.keepAspectRatio = free end
    if sp.width ~= w or sp.height ~= h then sp.width = w; sp.height = h end
end
function M.dshopCardSync()
    local big = M.dshopScene
    if big ~= nil then
        if big:Equals(nil) then M.dshopScene = nil
        else
            local k = sceneScale(big:GetComponent('UITexture'))
            if k and math.abs(big.localScale.x - k) > 0.001 then big.localScale = CS.UnityEngine.Vector3(k, k, 1) end
        end
    end
    for prot, kind in pairs(M.dshopCards) do
        local cur = prot.BattleCurtainTex
        if cur == nil or cur:Equals(nil) then M.dshopCards[prot] = nil
        elseif kind == 118 then
            local t = cur.transform.parent.parent:Find('AvatarIdle/AvatarIdle')
            local sp = t and t.gameObject.activeInHierarchy and t:GetComponent('UISprite')
            if sp then idleCard(sp) end
        elseif cur.gameObject.activeInHierarchy or kind == 91 then
            local t, s = cur.transform, nil
            if kind == 3 then s = prot.dshopCurCard and prot.dshopCurCard.x * M.DSHOP_CURTAIN_CARD
            else
                t = t.parent.parent:Find('MainScene/Tishen')
                local x = t and t:GetComponent('UITexture')
                s = sceneScale(x)
            end
            if s and math.abs(t.localScale.x - s) > 0.001 then t.localScale = CS.UnityEngine.Vector3(s, s, 1) end
        end
    end
end
function M.dshopKindCard(prot, data)
    local mine = data ~= nil and M.dshopIs(data.shopID)
    if M.dshopCards[prot] == 91 and not (mine and data.type == 91) then
        local x = prot.BattleCurtainTex.transform.parent.parent:Find('MainScene/Tishen')
        if x then x.localScale = CS.UnityEngine.Vector3(1, 1, 1) end
    end
    M.dshopCards[prot] = mine and (data.type == 3 or data.type == 91 or data.type == 118) and data.type or nil
    if data == nil or not M.dshopIs(data.shopID) then
        if prot.dshopCurCard then prot.BattleCurtainTex.transform.localScale = prot.dshopCurCard end
        return
    end
    if data.type ~= 3 then return end
    local t = prot.BattleCurtainTex.transform
    prot.dshopCurCard = prot.dshopCurCard or t.localScale
    local b = prot.dshopCurCard
    t.localScale = CS.UnityEngine.Vector3(b.x * M.DSHOP_CURTAIN_CARD, b.y * M.DSHOP_CURTAIN_CARD, 1)
    prot.RBLb.text = '决斗幕布' -- the tab's (and the hall's) own name for it
end
-- beside the vertical column the frame is narrower and "+600" touched 查看详情: the charm / attribute group moves left there
M.DSHOP_INFO_DX = -55
function M.dshopInfoPlace(prot)
    local shop = prot.gameObject:GetComponent('UIShopBaseLuaWrapper')
    local id = shop and shop.ShopId or 0
    local dx = id >= M.DSHOP_SECOND_MIN and id <= M.DSHOP_SECOND_MAX and M.DSHOP_INFO_DX or 0
    prot.dshopInfo = prot.dshopInfo or {}
    for _, name in ipairs({'CharmItem', 'AttributeItem'}) do
        for i = 1, 2 do
            local g = prot[name] and prot[name][i]
            if g ~= nil and not g:Equals(nil) then
                local k = name .. i
                local p = prot.dshopInfo[k] or g.transform.localPosition
                prot.dshopInfo[k] = p
                g.transform.localPosition = CS.UnityEngine.Vector3(p.x + dx, p.y, p.z)
                -- the caption ("Sức hút:") sat on the icon: a few pixels of air
                local cap = g.transform:Find('LeftLabelLb')
                if cap then
                    local q = prot.dshopInfo[k .. 'c'] or cap.localPosition
                    prot.dshopInfo[k .. 'c'] = q
                    cap.localPosition = CS.UnityEngine.Vector3(q.x - (M.dshopIs(id) and 10 or 0), q.y, q.z)
                    -- a caption wider than the Vietnamese one (魅力值:) ran under the column: its group stands that much further right
                    local lb = dx ~= 0 and name == 'CharmItem' and cap:GetComponent('UILabel')
                    local over = lb and math.min(30, lb.printedSize.x - 54) or 0
                    if over > 0 then g.transform.localPosition = CS.UnityEngine.Vector3(p.x + dx + over, p.y, p.z) end
                end
            end
        end
    end
end
function M.dshopPatch(this, prot, priv)
    local log = M.dshopLog
    local tips = prot.SetTipsInfo
    if type(tips) == 'function' then
        prot.SetTipsInfo = function(data, ...)
            local r = tips(data, ...)
            for _, f in ipairs({'dshopBackdrop', 'dshopSkinBig', 'dshopNameCard', 'dshopInfoPlace', 'dshopKinds'}) do
                local ok, e = pcall(M[f], prot, data)
                if not ok and not M[f .. 'Err'] then M[f .. 'Err'] = true; log(f .. ' error ' .. tostring(e)) end
            end
            return r
        end
    else log('no SetTipsInfo') end
    -- 24/12: what was bought is shown in the game's 恭喜获得 panel (M.dshopGot) instead of the one-second line of text
    local resp = this.ResponseCallbackWithJson
    if type(resp) == 'function' then
        this.ResponseCallbackWithJson = function(self, ret, msg, act, cmd, json, ...)
            if cmd == 102 and ret == 0 then
                local ok, shown = pcall(function()
                    local shop = prot.gameObject:GetComponent('UIShopBaseLuaWrapper').ShopId
                    if not M.dshopIs(shop) then return false end
                    if not M.dshopGot(cjson.decode(json).reward_list) then return false end
                    CS.KH.KHPluginManager.Instance:SendMessage('Shopping', 'RefreshShop', shop)
                    return true
                end)
                if ok and shown then return end
                if not ok then log('buy panel error ' .. tostring(shown)) end
            end
            return resp(self, ret, msg, act, cmd, json, ...)
        end
    end
    for _, name in ipairs({'OnInitData', 'RefreshData'}) do
        local f = this[name]
        if type(f) == 'function' then
            this[name] = function(self, ...)
                local okS, isD = pcall(M.dshopSelect, prot)
                if not okS then log('select error ' .. tostring(isD)) end
                log(name .. ' shop=' .. tostring(prot.gameObject:GetComponent('UIShopBaseLuaWrapper').ShopId) .. ' dollar=' .. tostring(isD))
                local r = table.pack(f(self, ...))
                local okT, eT = pcall(M.dshopListTop, prot, isD == true)
                if not okT and not M.dshopTopErr then M.dshopTopErr = true; log('list top error ' .. tostring(eT)) end
                return table.unpack(r, 1, r.n)
            end
        end
    end
end
-- 24/12 (user: "bỏ cái khung đầu che cho nhìn rộng hơn"): the card list of the 1038 frame began below an ornament band, half a card high.
-- In a Phiếu tab the list's clip starts at the frame's top (three whole cards); any other 1038 shop keeps its own.
M.DSHOP_LIST = {y = 12, h = 478}
function M.dshopListTop(prot, mine)
    local t = prot.gameObject.transform:Find('Container/CenterBottom/PanelContainer/Container/ContentSwitch/state0/ContainerRight/Hole (1)/RightScrollList/KHScrollList/ScrollView')
    local p = t and t:GetComponent('UIPanel')
    if p == nil then return end
    local c = p.baseClipRegion
    if prot.dshopList == nil then
        if not mine then return end
        prot.dshopList = c
    end
    local o = prot.dshopList
    local y, h = mine and M.DSHOP_LIST.y or o.y, mine and M.DSHOP_LIST.h or o.w
    if c.y == y and c.w == h then return end
    p.baseClipRegion = CS.UnityEngine.Vector4(o.x, y, o.z, h)
    t:GetComponent('UIScrollView'):ResetPosition()
end
-- 23/12: sold for Phiếu (点券 91018), not "$": the 1038 goods price {id 91018} and the ninja card / panel price are drawn by
-- the client as its own 点券 prices and bought by its own commands (RUN 102 / ZONE_COM_NINJA_UPSTAR_BUY), so the "$" price
-- labels and the "$" wallet buys of the prototype are gone; only the ShopId switch above (and the hidden countdown) stay.
-- 23/12: the ninja card container (UI/Shopping/ShopLimitContainer/NinjaLimitShop, C# NinjaShop) is shared with 限时点券 忍者商店
-- and keeps its own ShopId (212): its first query uses the selected tab, but after a buy it asks again with ShopId — the 212 goods
-- then replaced ours. While a Phiếu ninja tab is selected its ShopId is that tab; any other tab gets the original id back.
function M.dshopNinjaSync(root)
    local model = CS.KH.KHPluginManager.Instance:GetModel('Shopping')
    local cur = model and model.curShopId
    local c = M.dshopNL
    if c == nil or c:Equals(nil) then
        local go = root:Find('NinjaLimitShop(Clone)')
        if go == nil then return end
        c = go:GetComponent('NinjaShop'); M.dshopNL = c
        if c == nil then return end
        M.dshopNLBase = M.dshopNLBase or (not M.dshopIs(c.ShopId) and c.ShopId) or nil
    end
    local mine = M.dshopIs(cur) and M.DSHOP_NINJA ~= nil and M.DSHOP_NINJA[cur]
    -- rank tabs: the client lays them out All C B A S; ours read All S A B C (the items only swap places, each keeps its own filter)
    local fg = c.gameObject:GetComponentInChildren(typeof(CS.KH.FilterGrid), true)
    local g = fg and fg.transform:Find('Grid')
    if g and g.childCount == 5 then
        local w = fg.length
        for i = 1, 4 do
            local it = g:GetChild(i)
            local x = w * (mine and 5 - i or i)
            local q = it.localPosition
            if math.abs(q.x - x) > 0.5 then it.localPosition = CS.UnityEngine.Vector3(x, q.y, q.z) end
        end
    end
    if mine then
        if c.ShopId ~= cur then c.ShopId = cur; M.dshopLog('ninja ShopId -> ' .. tostring(cur)) end
    elseif M.dshopNLBase and c.ShopId ~= M.dshopNLBase then
        c.ShopId = M.dshopNLBase
    end
    M.dshopNinjaLink(c, mine and true or false)
end
-- 24/12: the link 获取限时点券 below the ninja list leads to tickets the Phiếu tab does not take: hidden here, back on the other tabs.
function M.dshopNinjaLink(c, mine)
    local jump = c.transform:Find('Container/LimitJumpContainer')
    if jump then
        if mine and jump.gameObject.activeSelf then jump.gameObject:SetActive(false); M.dshopJumpOff = true
        elseif not mine and M.dshopJumpOff then jump.gameObject:SetActive(true); M.dshopJumpOff = nil end
    end
end
M.DSHOP_NINJA = M.DSHOP_NINJA or {[9101] = true} -- the Phiếu ninja tabs (dollar-shop.json "style": "ninja")
-- 23/12: sub-tabs as a vertical column (as 限时点券商店 → 装扮商店). ShoppingTabContainer draws the third level of a branch as the
-- column (ZhuangbanTab / ShopTabSmall) when IsSpecialSecondTab accepts the node: its shop id is in avatarShopSecondTab
-- (110,111,109,130,133,132,134,135,215…222,138801,138901), otherwise as the horizontal ShoppingInnerTab row (7 tabs no longer fit).
-- Our level-3 tabs (dollar-shop.json groups, ids 9111…9199 by convention) are added to that list whenever a container exists.
M.DSHOP_SECOND_MIN, M.DSHOP_SECOND_MAX = 9111, 9199
-- The act-1038 frame's ANCHOR_SHOP_CENTER is anchored left to TabBgSpr (the level-2 column), so the new column hid its left part:
-- on a column tab its left anchor is moved right by the column width (DSHOP_COL_W, UI units), on any other tab put back.
M.DSHOP_COL_W = 120
M.DSHOP_SWITCH = 'Container/CenterBottom/PanelContainer/Container/ContainerLeft/Panel/NguiClip/AvatarRecommendShopSwitch/'
M.DSHOP_HALO_PATH = 'Container/CenterBottom/PanelContainer/Container/ContainerLeft/Panel/NguiClip/AvatarRecommendShopSwitch/MoveShadowController/AvatarHallMoveShadowController/AllContainer/Center'
function M.dshopFitContent(cr)
    local model = CS.KH.KHPluginManager.Instance:GetModel('Shopping')
    local cur = tonumber(model and model.curShopId) or 0
    local want = cur >= M.DSHOP_SECOND_MIN and cur <= M.DSHOP_SECOND_MAX
    local t = cr.transform
    for i = 0, t.childCount - 1 do
        local c = t:GetChild(i)
        if c.name:find('^Act_1038') then
            local a = c:Find('ANCHOR_SHOP_CENTER')
            local r = a and a:GetComponent(typeof(CS.UIRect))
            if r ~= nil then
                M.dshopFitBase = M.dshopFitBase or {}
                local key = r:GetInstanceID()
                local base = M.dshopFitBase[key]
                if base == nil then base = r.leftAnchor.absolute; M.dshopFitBase[key] = base end
                local need = want and base + M.DSHOP_COL_W or base
                if r.leftAnchor.absolute ~= need then r.leftAnchor.absolute = need; r:UpdateAnchors() end
            end
            -- 移动光圈: the two ninja and their halos were laid out for the full width (mine under the column, both cut by the
            -- price bar): beside the column the pair moves to the middle of the free part and a little up
            local m = c:Find(M.DSHOP_HALO_PATH)
            if m then
                M.dshopHaloBase = M.dshopHaloBase or {}
                local key = m:GetInstanceID()
                local b = M.dshopHaloBase[key]
                if b == nil then b = m.localPosition; M.dshopHaloBase[key] = b end
                local x, y = b.x + (want and 155 or 0), b.y + (want and 28 or 0)
                local q = m.localPosition
                if math.abs(q.x - x) > 0.5 or math.abs(q.y - y) > 0.5 then m.localPosition = CS.UnityEngine.Vector3(x, y, b.z) end
            end
            -- 战斗BGM / 大厅BGM: the round cover, the same way
            for _, name in ipairs({'DuelSceneBGMController', 'MainSceneBGMController'}) do
                local g = c:Find(M.DSHOP_SWITCH .. name .. '/BGMTexture')
                if g then
                    M.dshopHaloBase = M.dshopHaloBase or {}
                    local key = g:GetInstanceID()
                    local b = M.dshopHaloBase[key]
                    if b == nil then b = {g.localPosition, g.localScale}; M.dshopHaloBase[key] = b end
                    local x, y, k = b[1].x + (want and 85 or 0), b[1].y + (want and 24 or 0), want and 0.9 or 1
                    local q = g.localPosition
                    if math.abs(q.x - x) > 0.5 or math.abs(q.y - y) > 0.5 then
                        g.localPosition = CS.UnityEngine.Vector3(x, y, b[1].z)
                        g.localScale = CS.UnityEngine.Vector3(b[2].x * k, b[2].y * k, 1)
                        local mt = g:Find('MainTexture') -- larger than its clip: the round cover lost its top and bottom
                        if mt then
                            local s = mt.localScale
                            local n = want and 0.86 or 1
                            mt.localScale = CS.UnityEngine.Vector3(s.x < 0 and -n or n, n, 1)
                        end
                    end
                end
            end
        end
    end
end
-- the vertical column was made for up to 7 tabs: with more it ran over the bottom bar and did not scroll. While a Phiếu column
-- tab is shown the grid gets its own clipped panel + scroll view and starts one row higher (8 rows visible); else it is put back.
M.DSHOP_COL = {up = 60, top = 30, bottom = -454, w = 126}
function M.dshopColumn(tc)
    local grid = tc.specialSecondGrid
    if grid == nil or grid:Equals(nil) then return end
    local go, t = grid.gameObject, grid.transform
    local model = CS.KH.KHPluginManager.Instance:GetModel('Shopping')
    local cur = tonumber(model and model.curShopId) or 0
    local want = cur >= M.DSHOP_SECOND_MIN and cur <= M.DSHOP_SECOND_MAX
    local V, k = CS.UnityEngine.Vector3, M.DSHOP_COL
    local st = M.dshopColSt
    if st == nil or st.go ~= go then st = {go = go, pos = t.localPosition, on = false, names = {}}; M.dshopColSt = st end
    if want and not st.on then
        if st.panel == nil then
            go:SetActive(false) -- the tabs' widgets join the new panel when they are enabled again
            local up = t.parent:GetComponentInParent(typeof(CS.UIPanel))
            st.panel = go:AddComponent(typeof(CS.UIPanel))
            st.panel.depth = (up and up.depth or 321) + 1
            st.view = go:AddComponent(typeof(CS.UIScrollView))
            st.view.dragEffect = CS.UIScrollView.DragEffect.MomentumAndSpring
            st.view.disableDragIfFits = true
            go:SetActive(true)
            st.view.movement = CS.UIScrollView.Movement.Vertical -- (Awake resets it)
        end
        st.panel.clipping = CS.UIDrawCall.Clipping.SoftClip
        st.panel.clipSoftness = CS.UnityEngine.Vector2(1, 4)
        st.panel.baseClipRegion = CS.UnityEngine.Vector4(0, (k.top + k.bottom) / 2, k.w, k.top - k.bottom)
        st.panel.clipOffset = CS.UnityEngine.Vector2(0, 0)
        st.view.enabled = true
        t.localPosition = V(st.pos.x, st.pos.y + k.up, st.pos.z)
        st.on = true
    elseif not want and st.on then
        st.view:DisableSpring(); st.view.enabled = false
        st.panel.clipOffset = CS.UnityEngine.Vector2(0, 0)
        st.panel.clipping = CS.UIDrawCall.Clipping.None
        t.localPosition = st.pos
        st.on = false
    end
    if st.on then -- (the shop makes the tabs again when it opens a branch, so every pass looks at them)
        for i = 0, t.childCount - 1 do
            local c = t:GetChild(i).gameObject
            local d = c:GetComponent('UIDragScrollView')
            if d == nil then d = c:AddComponent(typeof(CS.UIDragScrollView)) end
            if d.scrollView ~= st.view then d.scrollView = st.view end
            -- the picked tab's label takes the short name of the unpicked one ("Đã phân thắng bại" ran out of the tab)
            local a, b = t:GetChild(i):Find('Switch/Nor/NameLb'), t:GetChild(i):Find('Switch/Sel/NameLb')
            a, b = a and a:GetComponent('UILabel'), b and b:GetComponent('UILabel')
            if a and a.gameObject.activeInHierarchy then
                -- from the second opening of the shop on, the localization layer gives the long names: keep the shortest seen of each
                local s = a.text:gsub(' +$', '')
                local zh = M.rev and M.rev[s]
                if zh then
                    M.dshopShortest = M.dshopShortest or {}
                    local k = M.dshopShortest[zh]
                    if k == nil or #s < #k then M.dshopShortest[zh] = s
                    elseif #s > #k then a.text = k .. ' ' end
                end
                st.names[i] = a.text:gsub(' +$', '')
            end
            if b and st.names[i] and b.text ~= st.names[i] and b.text ~= st.names[i] .. ' ' then b.text = st.names[i] .. ' ' end -- (the space: the localization layer turns the bare short text back into the long one)
        end
    end
end
-- 23/12 (user: "sao nó bị trống"): the 个人信息 (121) preview is a whole profile page on UIPanels of its own at depth 302+, but the
-- shop frame's panel, which draws the page's background, is at 318 here: the page was behind its own background. The page's panels go
-- up together, just above the frame. A page is made when first picked and may get its depth again, so this looks at them all the time.
M.DSHOP_PAGE = M.DSHOP_LEFT .. 'Panel/NguiClip/AvatarRecommendShopSwitch/UserInfoController'
M.dshopPageUp = {}
function M.dshopPageSync(cr)
    for i = 0, cr.childCount - 1 do
        local c = cr:GetChild(i)
        local ctl = c.gameObject.activeInHierarchy and c:Find(M.DSHOP_PAGE)
        local rv = ctl and ctl.gameObject.activeInHierarchy and ctl:Find('AvatarController/AllContainer/AvatarCurShow/UserInfoReview')
        local own = rv and rv:GetComponent('UIPanel')
        if own and not own:Equals(nil) then
            local frame = ctl:GetComponentInParent(typeof(CS.UIPanel))
            local id = rv:GetInstanceID()
            local st = M.dshopPageUp[id]
            if st == nil and frame and own.depth <= frame.depth then st = {by = frame.depth + 1 - own.depth, at = {}}; M.dshopPageUp[id] = st end
            if st then
                local ps = rv:GetComponentsInChildren(typeof(CS.UIPanel), true)
                for k = 0, ps.Length - 1 do
                    local q = ps[k]
                    local key = q:GetInstanceID()
                    if st.at[key] ~= q.depth then st.at[key] = q.depth + st.by; q.depth = st.at[key] end
                end
            end
        end
    end
end
-- perf1224: everything below runs only while the shop window is open. Closed (hall, battles) = one look-up in the game's own window
-- list, 5 times a second; before, GameObject.Find went over the whole scene 9 times a second everywhere.
function M.dshopView()
    local v = M.dshopV
    if v == nil or v:Equals(nil) then
        v = CS.KH.KHUIManager.LuaGetInstance():FindWindowBy('Shopping/ShoppingMainView')
        M.dshopV = v
    end
    -- (a closed shop window stays loaded, hidden)
    if v ~= nil and not v:Equals(nil) and v.gameObject.activeInHierarchy then return v end
end
-- 25/12 (players: the sub-tabs lie in a row again): the container makes its tabs right after init(), in a coroutine; the 0.2 s pass
-- below often came later and the row was drawn. The list is now filled when the container first asks IsSpecialSecondTab (column or
-- row?) for a tab, so it is never late; the pass stays as a spare. (init itself is already taken by a Tencent hotfix.)
function M.dshopSecondAdd(tc)
    if tc == nil or tc:Equals(nil) or (M.dshopTC ~= nil and not M.dshopTC:Equals(nil) and M.dshopTC == tc) then return end
    local BF = CS.System.Reflection.BindingFlags
    local f = tc:GetType():GetField('avatarShopSecondTab', BF.Instance | BF.Public | BF.NonPublic)
    local list = f and f:GetValue(tc)
    if list == nil then return end
    if not list:Contains(M.DSHOP_SECOND_MIN) then
        for id = M.DSHOP_SECOND_MIN, M.DSHOP_SECOND_MAX do list:Add(id) end
        M.dshopLog('second tabs added')
    end
    M.dshopTC = tc
end
function M.dshopHookTabs()
    if M.dshopTabsHook then return end
    local O = CS.KH.ShoppingTabContainer
    local F = '_IsSpecialSecondTab_1x121'
    pcall(xlua.private_accessible, O)
    if O == nil or O[F] ~= nil then M.dshopTabsHook = 'taken'; return end
    local h
    h = CS.ILRuntime.ILBridge(function(a)
        local ok, e = pcall(M.dshopSecondAdd, a[0])
        if not ok then M.dshopLog('second tabs error ' .. tostring(e)) end
        O[F] = nil
        local okN, r = pcall(function() return a[0]:IsSpecialSecondTab(a[1]) end)
        O[F] = h
        if not okN then error(r, 0) end
        return r
    end)
    O[F] = h
    M.dshopTabsHook = h
end
function M.dshopSecondSync()
    local v = M.dshopView()
    if v == nil then return end
    local cr, tc = v.ContentParentObj, v.TabsContainer
    local okA, eA = pcall(M.dshopSecondAdd, tc) -- (first and on its own: an error further down must not cost the column)
    if not okA and not M.dshopSecErr then M.dshopSecErr = true; M.dshopLog('second tabs error ' .. tostring(eA)) end
    if cr == nil or cr:Equals(nil) then return end
    M.dshopNinjaSync(cr.transform)
    M.dshopFitContent(cr)
    M.dshopPageSync(cr.transform)
    M.dshopCardSync()
    if tc then M.dshopColumn(tc) end
end
-- 24/12 (user: "khi bấm vào tiệm, mặc định sẽ là cửa hàng phiếu"): the hall's 商城 icon opens the shop without a shop id; the game then
-- goes through QueryMonthCardGuideThenOpen(first shop of the tree) to 每月福袋 (7). Every other way in (去购买, events, jumps) names its
-- shop and does not come here. The shop tree is loaded by now: a closed Phiếu shop is not in it and the game's own choice stays.
function M.dshopHome()
    local model = CS.KH.KHPluginManager.Instance:GetModel('Shopping')
    local dict = model.shopEntryDict
    if dict:ContainsKey(9101) then return 9101 end -- Ninja; none on sale: the next tab that is
    if dict:ContainsKey(9102) then return 9102 end
    for id = M.DSHOP_SECOND_MIN, M.DSHOP_SECOND_MAX do if dict:ContainsKey(id) then return id end end
    if dict:ContainsKey(9103) then return 9103 end
end
function M.dshopHookHome()
    if M.dshopHomeHook then return end
    local O = CS.KH.ShoppingOperation
    local F = '_QueryMonthCardGuideThenOpen_1x52'
    if O == nil or O[F] ~= nil then M.dshopHomeHook = 'taken'; return end
    pcall(xlua.private_accessible, O)
    local h
    h = CS.ILRuntime.ILBridge(function(a)
        local ok, id = pcall(M.dshopHome)
        if not ok then M.dshopLog('home error ' .. tostring(id)); id = nil end
        if id and pcall(function() a[0]:OpenSystem(id) end) then return end
        O[F] = nil
        local okN, e = pcall(function() a[0]:QueryMonthCardGuideThenOpen(a[1]) end)
        O[F] = h
        if not okN then error(e, 0) end
    end)
    O[F] = h
    M.dshopHomeHook = h
end
if M.tick then
    local tickS, nextS = M.tick, 0
    M.tick = function(...)
        local now = CS.UnityEngine.Time.realtimeSinceStartup
        if now >= nextS then
            nextS = now + 0.2
            if not M.dshopHomeHook then
                local okH, eH = pcall(M.dshopHookHome)
                if not okH then M.dshopHomeHook = 'error'; M.dshopLog('home hook ' .. tostring(eH)) end
            end
            if not M.dshopTabsHook then
                local okT, eT = pcall(M.dshopHookTabs)
                if not okT then M.dshopTabsHook = 'error'; M.dshopLog('tabs hook ' .. tostring(eT)) end
            end
            local ok, e = pcall(M.dshopSecondSync)
            if not ok and not M.dshopSecErr then M.dshopSecErr = true; M.dshopLog('second sync error ' .. tostring(e)) end
        end
        return tickS(...)
    end
end
-- 23/12 (user: "nhìn chữ vẫn bị nhoè xấu"): the picked top tab of the shop draws its name three times (black + cream outline over a
-- white and a black outlined copy). Made for bold Chinese type, the rings ran into each other on the thin Latin one: a translated
-- name keeps the top layer only. (M.adj runs for translated labels only, so Chinese keeps the original look.)
if M.adj then
    local adjS = M.adj
    function M.adj(label, zh, tr)
        local out = adjS(label, zh, tr)
        pcall(function()
            local n = label.name
            if n ~= 'OneSelectLbl' and n ~= 'ThreeSelectLbl' then return end
            local t = label.transform
            if not string.find(t.parent.parent.parent.name, 'ShoppingTab', 1, true) then return end
            for i = 0, t.childCount - 1 do
                local g = t:GetChild(i).gameObject
                if g.activeSelf and (string.find(g.name, 'Shadow', 1, true) or string.find(g.name, 'Outline', 1, true)) then g:SetActive(false) end
            end
        end)
        return out
    end
end
-- 24/12 (user: "khi mua xong không có hiệu ứng gì báo cho người chơi biết là đã nhận được gì cả"): the 恭喜获得 panel after every buy of
-- the Phiếu shop. The act-1038 tabs come from M.dshopPatch above. The ninja tab's reply (ZONE_COM_NINJA_UPSTAR_BUY) is read by C#,
-- which shows nothing for fragments: its 3 award {1 item, 2 count} (server DollarBuy) is shown here.
function M.dshopGot(list)
    if type(list) ~= 'table' or #list == 0 then return false end
    local ok, e = pcall(function() ActLib.PopUp.ShowCommonRewardResultPanel(list, nil) end)
    if not ok then M.dshopLog('reward panel error ' .. tostring(e)) end
    return ok
end
M.sendHooks[50607185] = function(body, callback)
    local ok, id = pcall(function() return M.pbFields(M.pbBytes(body))[1] or 0 end)
    if not ok or not M.dshopIs(id // 100000) or not callback then return nil end
    return function(bytes, ...)
        local r = callback(bytes, ...)
        pcall(function()
            local top = M.pbFields(M.pbBytes(bytes))
            if (top[1] and M.pbFields(top[1])[1] or 0) ~= 0 or not top[3] then return end
            local a = M.pbFields(top[3])
            M.dshopGot({{id = a[1], count = a[2] or 1}})
        end)
        return r
    end
end
-- The same container keeps the 212 shop's id until M.dshopNinjaSync has seen it: a goods query (ZONE_COM_NINJA_UPSTAR_QUERY {1 shop}) sent
-- before that filled our tab with the 212 goods. While our ninja tab is the selected one, the query always names it.
M.sendHooks[50607184] = function(body)
    local cur = CS.KH.KHPluginManager.Instance:GetModel('Shopping').curShopId
    if not (M.dshopIs(cur) and M.DSHOP_NINJA[cur]) or type(body) ~= 'string' then return nil end
    local v = M.dshopView()
    if v == nil or M.pbFields(body)[1] == cur then return nil end
    M.dshopLog('ninja query -> ' .. tostring(cur))
    return nil, M.pbInt(1, cur)
end
-- loafix1224 (user 24/12: "đoạn không có tin gì cả"): the bar of RichBroadcastRoller could stay for good, with its old text or with
-- none. A line starts / ends through the finished callback of the text's TweenAlpha; when the next line comes (or the lobby is covered)
-- during that fade the callback is lost: StartRoll never runs, Update() no longer ends the line and a new line cannot push it out
-- (seen on 5560: "dong 40" of 6 s still there minutes later). Faded out at that moment = an empty gold bar. Watch: a line 3 s over
-- its ShowTime, or without visible text for 2 s, is removed the way its own end animation does it, and the next one starts.
if M.loa and M.tick then
    local Q, tickL, nextL = M.loa, M.tick, 0
    Q.freed, Q.live = 0, {} -- several panels (lobby, a window) can each show a bar
    function Q.track(r, now)
        for _, x in ipairs(Q.live) do if x.r == r then x.at, x.dim = now, nil; return end end
        Q.live[#Q.live + 1] = {r = r, at = now}
    end
    -- After an update the pack kept on the phone runs first and its loa1224 hook stays (if not M.loa): put this file's hook over it.
    pcall(function()
        local R = CS.RichBroadcastRoller
        local h
        h = CS.ILRuntime.ILBridge(function(args)
            local r, m = args[0], args[1]
            pcall(function() if Q.player(m) and m.extraParam3 > Q.show then m.extraParam3 = Q.show; Q.capped = Q.capped + 1 end end)
            R._SetContent_1x218 = nil
            local ok2, e2 = pcall(function() r:SetContent(m) end)
            R._SetContent_1x218 = h
            Q.track(r, UE.Time.realtimeSinceStartup)
            if not ok2 then error(e2, 0) end
        end)
        hooks.loaSet = h -- the older hook restores this name, never itself
        R._SetContent_1x218 = h
    end)
    -- true = nothing left to watch
    function Q.stuck(x, now)
        local r = x.r
        if r:Equals(nil) then return true end
        local show = r.ShowTime
        if not r.gameObject.activeInHierarchy then -- covered: the client ends it itself once it is back
            x.dim = nil
            if x.at < now - show then x.at = now - show end
            return false
        end
        local alpha = r.TextAlpha
        if alpha ~= nil and not alpha:Equals(nil) and alpha.value < 0.15 then x.dim = x.dim or now else x.dim = nil end
        if now - x.at <= show + 3 and not (x.dim and now - x.dim > 2) then return false end
        local p = r:GetComponentInParent(typeof(CS.BroadcastRollerThreadPanel))
        if p == nil or p:Equals(nil) then return true end
        Q.freed = Q.freed + 1
        pcall(UE.Debug.Log, 'NarutoLang loafix1224 freed ' .. Q.freed)
        if p.currentRoller == r then p:OnRollEndAnimationFinished() else UE.Object.Destroy(r.gameObject) end
        return true
    end
    M.tick = function(...)
        local now = UE.Time.realtimeSinceStartup
        if now >= nextL and #Q.live > 0 then
            nextL = now + 0.25
            for i = #Q.live, 1, -1 do
                local ok, done = pcall(Q.stuck, Q.live[i], now)
                if not ok and not Q.err2 then Q.err2 = true; warn('loa watch', done) end
                if not ok or done then table.remove(Q.live, i) end
            end
        end
        return tickL(...)
    end
    pcall(UE.Debug.Log, 'NarutoLang loafix1224 on')
end
-- vsbot1226 (user 26/12: "kiểu công tắc ... cho người chơi dễ hiểu là đang chơi với người hay máy"): 忍术对战 (single mode) gets a
-- switch [对手][电脑] in the free part of its bottom bar. 对手 (default) = the usual matching, a human or the robot fallback; on 电脑 the
-- match request (ZONE_PVP_1V1_MATCH) carries field 200 = 1:
-- the server then queues for the robot only (2–7 s), rewards / tasks as any game (Pvp1v1Commands.VsBotTag; an older world ignores
-- the field). 对手 is the default,
-- the last choice is kept on the phone (user 26/12: "lưu lại lựa chọn cuối").
if M.tick and M.pbInt then
    local V = M.vs or {bot = UE.PlayerPrefs.GetInt('NarutoVsBot', 0) == 1}
    M.vs = V
    local WORDS = { -- usual matching, robot only, hint of each (user 26/12: the first one only speaks of players)
        zh = {'对手', '电脑', '匹配玩家', '与电脑对战'},
        vi = {'Đối thủ', 'Máy', 'Ghép với người chơi', 'Đấu với máy'},
        en = {'Opponent', 'Bot', 'Match with players', 'Fight a bot'},
        th = {'คู่ต่อสู้', 'บอท', 'จับคู่กับผู้เล่น', 'สู้กับบอท'},
        id = {'Lawan', 'Bot', 'Cari lawan pemain', 'Lawan bot'},
        ms = {'Lawan', 'Bot', 'Padan dengan pemain', 'Lawan bot'},
        pt = {'Rival', 'Bot', 'Buscar jogadores', 'Lutar contra bot'},
        ja = {'対戦相手', 'CPU', 'プレイヤーとマッチング', 'CPUと対戦'},
        ko = {'상대', '봇', '유저와 매칭', '봇과 대전'},
    }
    local ICONS = {'icon-juedouchang-haoyouqiecuo-70+70', 'icon-juedouchang-lianximoshi-70+70'} -- (the game's own: fist, practice)
    local SEG, H, SL = 146, 52, 14 -- one side, height, slant (the page's look: red + gold when chosen, black when not)
    -- a slanted box (twice the size, for sharp edges on large screens): fill colour top -> bottom, a rim of bw
    local function tex(key, w, h, bw, top, bot, rim)
        V.tex = V.tex or {}
        key = key .. w
        local t = V.tex[key]
        if t ~= nil and not t:Equals(nil) then return t end
        w, h, bw = w * 2, h * 2, bw * 2
        t = UE.Texture2D(w, h, UE.TextureFormat.RGBA32, false)
        t.wrapMode = UE.TextureWrapMode.Clamp; t.filterMode = UE.FilterMode.Bilinear; t.name = 'NarutoVs_' .. key
        local max, min, sl = math.max, math.min, SL * 2
        local n = h / math.sqrt(h * h + sl * sl)
        local cols = CS.System.Array.CreateInstance(typeof(UE.Color), w * h)
        for y = 0, h - 1 do
            local k, left = y / (h - 1), sl * (y + 0.5) / h
            for x = 0, w - 1 do
                local d = min((x + 0.5 - left) * n, (w - sl + left - x - 0.5) * n, y + 0.5, h - y - 0.5) -- distance to the edge
                local o, i = min(1, max(0, d)), min(1, max(0, d - bw + 0.5))
                local c = {}
                for m = 1, 4 do local f = bot[m] + (top[m] - bot[m]) * k; c[m] = rim[m] + (f - rim[m]) * i end
                cols[y * w + x] = UE.Color(c[1], c[2], c[3], c[4] * o)
            end
        end
        t:SetPixels(cols); t:Apply()
        V.tex[key] = t
        return t
    end
    local function child(parent, name, x, y)
        local g = UE.GameObject(name)
        g.layer = parent.layer
        g.transform:SetParent(parent.transform, false)
        g.transform.localPosition = UE.Vector3(x, y, 0)
        return g
    end
    local function picture(parent, name, x, t, w, h, depth)
        local u = child(parent, name, x, 0):AddComponent(typeof(CS.UITexture))
        local sh = UE.Shader.Find('Unlit/Transparent Colored')
        if sh ~= nil then u.shader = sh end
        u.mainTexture = t; u.width = w; u.height = h; u.depth = depth
        return u
    end
    local function text(parent, x, w, size, depth, s, font)
        local l = child(parent, 'NarutoText', x, 0):AddComponent(typeof(CS.UILabel)) -- (the name the translation layer leaves alone)
        if font.trueTypeFont ~= nil then l.trueTypeFont = font.trueTypeFont else l.bitmapFont = font.bitmapFont end
        l.fontSize = size
        l.overflowMethod = CS.UILabel.Overflow.ShrinkContent
        l.width = w; l.height = 30; l.depth = depth
        l.alignment = CS.NGUIText.Alignment.Center
        l.text = s
        return l
    end
    local function paint()
        local u = V.ui
        if u == nil or u.root:Equals(nil) then return end
        for i, l in ipairs(u.labels) do
            local on = (i == 2) == V.bot
            u.fills[i].gameObject:SetActive(on)
            l.color = on and UE.Color(1, 0.96, 0.82, 1) or UE.Color(0.62, 0.57, 0.48, 1)
            if u.icons[i] then u.icons[i].color = on and UE.Color.white or UE.Color(0.5, 0.5, 0.5, 1) end
        end
    end
    local function active(t, name) local c = t:Find(name); return c ~= nil and not c:Equals(nil) and c.gameObject.activeSelf end
    -- In the bar when it is free, else (the iOS replay button, the seasonal shop entries) just above it. (4:3 screens keep the
    -- page's 1138 units of width and add black bars, wider ones only add room.)
    local function place(root, buttons)
        local busy = active(buttons, 'LimitShop') or active(buttons, 'VisionBtn') or active(buttons, 'Sprite')
            or active(buttons.parent, 'IOS9ReplayContainer')
        local pos = busy and UE.Vector3(60, 88, 0) or UE.Vector3(-70 - SEG, -2, 0)
        if (root.localPosition - pos).sqrMagnitude > 0.01 then root.localPosition = pos end
    end
    local function build(buttons)
        local font
        local ls = buttons.root:GetComponentsInChildren(typeof(CS.UILabel), true)
        for k = 0, ls.Length - 1 do if ls[k].name == 'NarutoText' and ls[k].trueTypeFont ~= nil then font = ls[k]; break end end
        for k = 0, ls.Length - 1 do if font then break end; if ls[k].trueTypeFont ~= nil then font = ls[k] end end
        if font == nil then return end
        local w = WORDS[M.tc] or WORDS.en
        local g = child(buttons.gameObject, 'NarutoVsBot', 0, 0)
        local ok, e = pcall(function()
            local W = 2 * SEG + SL
            picture(g, 'Box', 0, tex('box', W, H, 1.5, {0.1, 0.07, 0.06, 0.95}, {0.03, 0.02, 0.02, 0.95}, {0.72, 0.52, 0.22, 1}), W, H, 30)
            V.ui = {root = g, labels = {}, fills = {}, icons = {}}
            local fill = tex('fill', SEG + SL, H, 2, {0.93, 0.13, 0.08, 1}, {0.5, 0.02, 0.02, 1}, {1, 0.83, 0.42, 1})
            local sprites = buttons.root:GetComponentsInChildren(typeof(CS.UISprite), true)
            for i = 1, 2 do
                local b = child(g, i == 1 and 'Usual' or 'Robot', (i - 1.5) * SEG, 0)
                V.ui.fills[i] = picture(b, 'Fill', 0, fill, SEG + SL, H, 31)
                local atlas
                for k = 0, sprites.Length - 1 do
                    local a = sprites[k].atlas
                    if a ~= nil and not a:Equals(nil) and a:GetSprite(ICONS[i]) ~= nil then atlas = a; break end
                end
                if atlas then
                    local sp = child(b, 'Icon', -SEG / 2 + 32, 1):AddComponent(typeof(CS.UISprite))
                    sp.atlas = atlas; sp.spriteName = ICONS[i]; sp.width = 46; sp.height = 46; sp.depth = 33
                    V.ui.icons[i] = sp
                end
                local l = text(b, atlas and 22 or 0, SEG - (atlas and 66 or 24), 28, 34, w[i], font)
                l.effectStyle = CS.UILabel.Effect.Outline; l.effectColor = UE.Color(0.12, 0.02, 0.01, 1)
                V.ui.labels[i] = l
                b:AddComponent(typeof(UE.BoxCollider)).size = UE.Vector3(SEG, H + 10, 1)
                local btn = b:AddComponent(typeof(CS.UIButton))
                btn.tweenTarget = nil
                CS.EventDelegate.Set(btn.onClick, CS.EventDelegate.Callback(function()
                    if V.bot == (i == 2) then return end
                    V.bot = i == 2
                    pcall(function() UE.PlayerPrefs.SetInt('NarutoVsBot', V.bot and 1 or 0); UE.PlayerPrefs.Save() end)
                    paint()
                    pcall(function() CS.KH.UIAPI.ShowMsgTip(w[2 + i]) end)
                end))
            end
            paint()
        end)
        if not ok then UE.Object.Destroy(g); V.failed = true; warn('vsbot', e); return end
        place(g.transform, buttons)
    end
    local tickV, nextV = M.tick, 0
    M.tick = function(...)
        local now = UE.Time.realtimeSinceStartup
        if now >= nextV and not V.failed then
            nextV = now + 0.4
            local ok, e = pcall(function()
                local go = UE.GameObject.Find('PVPRealtime.Start') -- (开战: only there while the single-mode page is on)
                go = go ~= nil and not go:Equals(nil) and go.transform.parent:Find('Buttons')
                if not go or go:Equals(nil) then return end
                local mine = go.transform:Find('NarutoVsBot')
                if mine == nil or mine:Equals(nil) then build(go.transform) else place(mine, go.transform) end
            end)
            if not ok then V.failed = true; warn('vsbot tick', e) end
        end
        return tickV(...)
    end
    M.sendHooks[50401554] = function(body)
        if not V.bot then return nil end
        return nil, (type(body) == 'string' and body or '') .. M.pbInt(200, 1)
    end
end
-- skilltip1226 (user 26/12): opening 战备 with (nearly) every ninja showed the players a designer's message, "角色90261001的技能902610801的
-- SkillGroup没找到": Tencent's own table has no row for a skill of 静音 90261001 and of 90055001 (904280801). Nothing else is wrong
-- there, so that message only goes to the log.
pcall(function()
    local T = CS.KH.UIAPI
    xlua.private_accessible(T)
    local h
    h = CS.ILRuntime.ILBridge(function(args)
        local s = tostring(args[0])
        if s:find('SkillGroup没找到', 1, true) then pcall(UE.Debug.Log, 'NarutoLang tip hidden: ' .. s); return end
        T._ShowMsgTip_1x229 = nil
        local ok, e = pcall(T.ShowMsgTip, args[0])
        T._ShowMsgTip_1x229 = h
        if not ok then error(e, 0) end
    end)
    hooks.msgTip = h
    T._ShowMsgTip_1x229 = h
end)
-- giftpick1226 (user 26/12: "mình không ghi được hãy chọn bao nhiêu vật phẩm được hả"): the choose list says 请选择您的物品 for every
-- box. For the boxes of the opening gift codes (server content/gift1226/packs.json, the same ids) the title says what to choose and
-- how many boxes the pack has ("5 chọn 3" = three boxes in one mail). No "box 1/3": the mail does not keep the order of the boxes.
-- The window is reused, so every opening writes the title (the game's own for other boxes).
pcall(function()
    local View = CS.KH.CommonSelectablePropView
    xlua.private_accessible(View)
    local BOX = {[230013] = {'n', 3}, [230107] = {'n', 3}, [230159] = {'n', 3}, [230126] = {'f', 3}, [230226] = {'f', 3},
        [230235] = {'f', 3}, [230011] = {'n', 2}, [230212] = {'n', 2}, [230158] = {'n', 1}, [230105] = {'n', 1}}
    -- n = one ninja, f = one outfit, k = how many boxes the pack has
    local TEXT = {vi = {n = 'Chọn 1 ninja', f = 'Chọn 1 trang phục', k = ' (gói có %d rương)'},
        en = {n = 'Choose 1 ninja', f = 'Choose 1 outfit', k = ' (%d boxes in this pack)'},
        id = {n = 'Pilih 1 ninja', f = 'Pilih 1 kostum', k = ' (paket berisi %d kotak)'},
        ms = {n = 'Pilih 1 ninja', f = 'Pilih 1 kostum', k = ' (pakej ada %d kotak)'},
        pt = {n = 'Escolha 1 ninja', f = 'Escolha 1 traje', k = ' (%d caixas no pacote)'},
        th = {n = 'เลือกนินจา 1 ตัว', f = 'เลือกชุด 1 ชุด', k = ' (แพ็กนี้มี %d กล่อง)'},
        ja = {n = '忍者を1名選択', f = '衣装を1着選択', k = '（全%d箱）'},
        ko = {n = '닌자 1명 선택', f = '의상 1벌 선택', k = ' (상자 총 %d개)'},
        zh = {n = '请选择1名忍者', f = '请选择1套时装', k = '（本礼包共%d个宝箱）'}}
    local ZH = '请选择您的物品'
    local function title(view)
        local b = BOX[tonumber(view.m_PropID)]
        local t = TEXT[M.tc] or TEXT.en
        local text = b and t[b[1]] .. (b[2] > 1 and format(t.k, b[2]) or '') or translate(ZH) or ZH
        local ls = view:GetComponentsInChildren(typeof(CS.UILabel), true)
        for i = 0, ls.Length - 1 do
            if ls[i].name == 'TitleLb' then ls[i].text = text; return end
        end
    end
    local h
    h = CS.ILRuntime.ILBridge(function(args)
        local view = args[0]
        View._OnOpenWindow_x = nil
        local ok, e = pcall(function() view:OnOpenWindow() end)
        View._OnOpenWindow_x = h
        if not ok then error(e, 0) end
        local ok2, e2 = pcall(title, view)
        if not ok2 then warn('giftpick', e2) end
    end)
    hooks.giftPick = h
    View._OnOpenWindow_x = h
end)
-- mailaward1226 (user 26/12: "chỉ có thư HOKAGE100 là thấy thôi", every other gift mail opened without its items): the game moves the
-- item cells of a mail along while its row is scrolled, and choosing another mail puts the row back to its start but not the cells,
-- so they stay outside the frame until the game restarts. After a scrolled row the cells go back to the first place as well.
pcall(function()
    local View = CS.UIMailMainView
    local Wrap = CS.UIWrapContentEx
    xlua.private_accessible(View)
    xlua.private_accessible(Wrap)
    xlua.private_accessible(CS.UIWrapContent)
    local h
    h = CS.ILRuntime.ILBridge(function(args)
        local view, info = args[0], args[1]
        local wrap = view.AwardWrapEx
        local moved = wrap.leftTopIndex ~= 0
        View._UpdateMailAward_1x231 = nil
        local ok, e = pcall(function() view:UpdateMailAward(info) end)
        View._UpdateMailAward_1x231 = h
        if not ok then error(e, 0) end
        if moved then
            local ok2, e2 = pcall(function() wrap:SortBasedOnScrollMovement(); wrap:ResetChildPositions() end)
            if not ok2 then warn('mailaward', e2) end
        end
    end)
    hooks.mailAward = h
    View._UpdateMailAward_1x231 = h
end)
-- mtimer1226 (testers 26/12: two players of one team saw 00:16 and 00:21): the matching page shows CurrentTime - startTime, and
-- CurrentTime jumps when the 120 s heartbeat (or the emulator) corrects the clock. While the page is open its startTime
-- follows the running time of the game instead, so the count goes on evenly and is the same on both phones.
pcall(function()
    local RM = CS.KH.RemoteModel
    local realtime, floor = function() return UE.Time.realtimeSinceStartup end, math.floor
    local open = {}
    for _, name in ipairs({'UICommonMatchPage', 'UICommonMatchPageV2'}) do
        local View = CS.KH[name]
        xlua.private_accessible(View)
        local h
        h = CS.ILRuntime.ILBridge(function(args)
            local view = args[0]
            View._OnOpenWindow_x = nil
            local ok, e = pcall(function() view:OnOpenWindow() end)
            View._OnOpenWindow_x = h
            if not ok then error(e, 0) end
            open[name] = {view, realtime()}
        end)
        hooks['mtimer' .. name] = h
        View._OnOpenWindow_x = h
    end
    local tick0 = M.tick
    M.tick = function(...)
        for name, o in pairs(open) do
            local ok, alive = pcall(function()
                if o[1]:Equals(nil) or not o[1].gameObject.activeInHierarchy then return realtime() - o[2] < 2 end
                local want = RM.Instance.CurrentTime - floor(realtime() - o[2])
                if o[1].startTime ~= want then o[1].startTime = want end
                return true
            end)
            if not ok or not alive then open[name] = nil end
        end
        return tick0(...)
    end
end)

-- TWGUARD tick/choose hooks (appended)
do
    local TW = M.twGuard
    if TW and not TW.hooked then
        TW.hooked = true
        local baseTick = M.tick0 or M.tick
        if baseTick then
            local wrapped = function(...)
                local now = UE.Time and UE.Time.realtimeSinceStartup or 0
                if now < (TW.abortUntil or 0) then pcall(TW.abortLang) end
                if TW.restoreAt and now >= TW.restoreAt then pcall(TW.restore) end
                if TW.nextCheck and now >= TW.nextCheck then TW.nextCheck = now + 10; pcall(TW.check) end
                return baseTick(...)
            end
            if M.tick0 then M.tick0 = wrapped else M.tick = wrapped end
        end
        if M.choose and not TW.chooseWrapped then
            TW.chooseWrapped = true
            local choose0 = M.choose
            M.choose = function(code, ...)
                if code == 'ja' or code == 'cn' then
                    TW.orig = TW.orig or NARUTO_SERVER_URL
                    NARUTO_SERVER_URL = TW.base
                    TW.restoreAt = (UE.Time and UE.Time.realtimeSinceStartup or 0) + 90
                else
                    pcall(TW.restore)
                end
                return choose0(code, ...)
            end
        end
    end
end
