// BYOK — additional screens for completeness:
// 1. SidebarSearch — sidebar with active search/results
// 2. DeleteConfirm — destructive confirmation
// 3. RateLimit — error state in conversation
// 4. SystemPrompt — settings sub-screen for system prompt editing

function SidebarSearch() {
  const results = [
    { t: "Linux Python Alias and Al...", h: "...alias python=python3..." },
    { t: "Python script not running", h: "...check python --version..." },
    { t: "Python virtualenv setup", h: "...python -m venv .venv..." },
  ];
  return (
    <Frame>
      <StatusBar />
      {/* search active */}
      <div style={{
        position: "absolute", left: 21, top: 90,
        width: 360, height: 60,
        display: "flex", alignItems: "center", gap: 12, padding: "0 21px",
        borderRadius: 18, background: "#fff",
        boxShadow: "0 2px 6px rgba(0,0,0,0.05)",
      }}>
        <Icon name="search" size={26} color="#0097DD" />
        <span style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 22, color: "#000" }}>
          python
        </span>
        <span style={{
          display: "inline-block", width: 2, height: 24,
          background: "#0097DD", marginLeft: 1,
          animation: "byok-blink 1s steps(2) infinite",
        }} />
        <div style={{ marginLeft: "auto", fontSize: 22, color: "#8E8E8E" }}>×</div>
      </div>

      <div style={{ position: "absolute", left: 0, right: 0, top: 170, padding: "0 24px" }}>
        <div style={{ fontFamily: "Ubuntu", fontSize: 12, fontWeight: 500, color: "#8E8E8E", letterSpacing: "0.06em", textTransform: "uppercase", marginBottom: 8 }}>
          3 results
        </div>
        <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
          {results.map((r, i) => (
            <div key={i} style={{
              background: "#fff", borderRadius: 14, padding: "14px 16px",
              boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
            }}>
              <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000" }}>
                {r.t.split(/(python)/i).map((p, j) => (
                  <span key={j} style={p.toLowerCase() === "python" ? { background: "#FFF4D6", padding: "0 2px", borderRadius: 3 } : {}}>{p}</span>
                ))}
              </div>
              <div style={{ fontFamily: "Ubuntu", fontSize: 13, color: "#8E8E8E", marginTop: 6, fontStyle: "italic" }}>{r.h}</div>
            </div>
          ))}
        </div>

        <div style={{ marginTop: 22, fontFamily: "Ubuntu", fontSize: 12, fontWeight: 500, color: "#8E8E8E", letterSpacing: "0.06em", textTransform: "uppercase", marginBottom: 8 }}>
          Recent searches
        </div>
        <div style={{ display: "flex", flexWrap: "wrap", gap: 8 }}>
          {["ubuntu", "alias", "venv", "pip install", "tar -xvzf"].map((t, i) => (
            <div key={i} style={{
              padding: "8px 14px", borderRadius: 20,
              background: "#fff", border: "1px solid #ECECEC",
              fontSize: 13, color: "#555",
            }}>{t}</div>
          ))}
        </div>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

function DeleteConfirm() {
  return (
    <Frame>
      <StatusBar />
      <SearchRow />
      <NewChatPill />
      <NavRow icon="settings" label="Settings" top={258} />
      <NavRow icon="chat" label="Chats" top={326} />
      <ChatList pinnedCount={3} highlightIndex={1} />

      <div style={{ position: "absolute", inset: 0, background: "rgba(0,0,0,0.55)" }} />

      <div style={{
        position: "absolute", left: 32, right: 32, top: 280,
        background: "#fff", borderRadius: 22, padding: "28px 24px 20px",
        textAlign: "center",
        boxShadow: "0 24px 60px rgba(0,0,0,0.25)",
      }}>
        <div style={{
          width: 56, height: 56, borderRadius: 16, background: "#FDEAEA",
          margin: "0 auto 14px",
          display: "flex", alignItems: "center", justifyContent: "center",
        }}>
          <Icon name="trash" size={28} color="#D24545" />
        </div>
        <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 20, color: "#000" }}>
          Delete this chat?
        </div>
        <div style={{ marginTop: 8, fontFamily: "Ubuntu", fontSize: 14, color: "#555", lineHeight: 1.45 }}>
          "Android Studio Setup Gui..." and all its messages will be removed from this device.
          <br />This cannot be undone.
        </div>
        <div style={{ marginTop: 22, display: "flex", gap: 10 }}>
          <div style={{
            flex: 1, height: 48, borderRadius: 24,
            background: "#F0F0F0",
            display: "flex", alignItems: "center", justifyContent: "center",
            fontFamily: "Ubuntu", fontWeight: 500, fontSize: 15, color: "#000",
          }}>Cancel</div>
          <div style={{
            flex: 1, height: 48, borderRadius: 24,
            background: "#D24545",
            display: "flex", alignItems: "center", justifyContent: "center",
            fontFamily: "Ubuntu", fontWeight: 500, fontSize: 15, color: "#fff",
            boxShadow: "0 6px 18px rgba(210,69,69,0.30)",
          }}>Delete</div>
        </div>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

function RateLimit() {
  return (
    <Frame>
      <StatusBar />
      <div style={{
        position: "absolute", left: 0, right: 0, top: 54, height: 60,
        display: "flex", alignItems: "center", padding: "0 16px",
      }}>
        <div style={{ position: "absolute", left: 16 }}><Icon name="menu" size={28} /></div>
        <div style={{ position: "absolute", left: 0, right: 0, textAlign: "center" }}>
          <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000" }}>Linux Python Alias…</div>
          <div style={{ fontFamily: "Ubuntu", fontSize: 11, color: "#8E8E8E", marginTop: 2 }}>Qwen Code Flash</div>
        </div>
        <div style={{ position: "absolute", right: 16 }}><Icon name="settings" size={28} /></div>
      </div>

      <div style={{ position: "absolute", left: 0, right: 0, top: 130, padding: "10px 16px" }}>
        <div style={{ display: "flex", justifyContent: "flex-end", marginBottom: 10 }}>
          <div style={{
            maxWidth: 280, background: "#0097DD", color: "#fff",
            padding: "10px 14px", borderRadius: "18px 18px 4px 18px",
            fontSize: 15, lineHeight: 1.4,
          }}>And to undo?</div>
        </div>

        {/* error bubble */}
        <div style={{ display: "flex" }}>
          <div style={{
            maxWidth: 320, background: "#FDEAEA", color: "#8A1F1F",
            padding: "12px 14px", borderRadius: "18px 18px 18px 4px",
            fontSize: 14, lineHeight: 1.45,
            border: "1px solid #F5C8C8",
          }}>
            <div style={{ fontWeight: 500, marginBottom: 6, display: "flex", alignItems: "center", gap: 6 }}>
              <span>⚠</span> Rate limit hit
            </div>
            <div style={{ color: "#7C2A2A" }}>
              Qwen returned <span style={{ fontFamily: "ui-monospace, monospace", fontSize: 12, background: "#FFF", padding: "1px 5px", borderRadius: 4 }}>429 too_many_requests</span>. Try again in a moment, or switch model.
            </div>
            <div style={{ display: "flex", gap: 8, marginTop: 12 }}>
              <div style={{
                padding: "8px 14px", borderRadius: 18,
                background: "#fff", color: "#8A1F1F",
                fontSize: 13, fontWeight: 500,
                border: "1px solid #F5C8C8",
              }}>↻ Retry</div>
              <div style={{
                padding: "8px 14px", borderRadius: 18,
                background: "#fff", color: "#000",
                fontSize: 13, fontWeight: 500,
                border: "1px solid #ECECEC",
              }}>Switch model</div>
            </div>
          </div>
        </div>
      </div>

      <Composer top={705} />
      <HomeIndicator />
    </Frame>
  );
}

function SystemPrompt() {
  return (
    <Frame>
      <StatusBar />
      <SettingsHeader title="System prompt" />
      <div style={{ position: "absolute", left: 16, right: 16, top: 130 }}>
        <div style={{ fontFamily: "Ubuntu", fontSize: 13, color: "#555", lineHeight: 1.5, padding: "0 4px 14px" }}>
          Sent at the start of every chat. Use it to set tone, persona, or constraints.
        </div>

        <div style={{
          background: "#fff", borderRadius: 16, padding: 16,
          boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
          fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace",
          fontSize: 13, lineHeight: 1.5, color: "#000",
          minHeight: 220,
        }}>
          You are a concise senior engineer.<br />
          Default to runnable code.<br />
          When showing a command, prefer POSIX shell.<br />
          If a question is ambiguous, ask one clarifying<br />
          question first.<span style={{
            display: "inline-block", width: 2, height: 16,
            background: "#0097DD", marginLeft: 1, verticalAlign: "-2px",
            animation: "byok-blink 1s steps(2) infinite",
          }} />
        </div>

        <div style={{ display: "flex", justifyContent: "space-between", padding: "8px 4px 18px", fontSize: 12, color: "#8E8E8E" }}>
          <span>Plain text · 4 lines</span>
          <span>168 / 4000</span>
        </div>

        <SectionLabel>Templates</SectionLabel>
        <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
          {[
            { t: "Engineer", d: "Concise, code-first" },
            { t: "Tutor", d: "Explain step by step" },
            { t: "Editor", d: "Improve writing in place" },
            { t: "Translator", d: "Render in target language" },
          ].map((tp, i) => (
            <div key={i} style={{
              background: "#fff", borderRadius: 12,
              padding: "10px 14px",
              display: "flex", alignItems: "center", justifyContent: "space-between",
              boxShadow: "0 1px 2px rgba(0,0,0,0.03)",
            }}>
              <div>
                <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 14, color: "#000" }}>{tp.t}</div>
                <div style={{ fontSize: 12, color: "#8E8E8E", marginTop: 1 }}>{tp.d}</div>
              </div>
              <div style={{ fontSize: 13, color: "#0097DD", fontWeight: 500 }}>Use</div>
            </div>
          ))}
        </div>
      </div>

      <div style={{
        position: "absolute", left: 20, right: 20, bottom: 32,
        height: 52, borderRadius: 26,
        background: "#0097DD", color: "#fff",
        display: "flex", alignItems: "center", justifyContent: "center",
        fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16,
        boxShadow: "0 8px 20px rgba(0,151,221,0.30)",
      }}>Save</div>
      <HomeIndicator />
    </Frame>
  );
}

window.__BYOK_EXTRA2_SCREENS__ = { SidebarSearch, DeleteConfirm, RateLimit, SystemPrompt };
