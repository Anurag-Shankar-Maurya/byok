// BYOK — additional screens to round out the flow:
// 1. Onboarding (welcome)
// 2. First-run key setup
// 3. Active chat (rich)
// 4. Model picker sheet
// 5. Attachment sheet
// 6. No-key error state
// Reuses Frame, StatusBar, HomeIndicator, Icon, palette from screens.jsx (loaded together).

// 1. Onboarding welcome
function Onboarding() {
  return (
    <Frame>
      <StatusBar />
      {/* skip */}
      <div style={{
        position: "absolute", right: 20, top: 64,
        fontFamily: "Ubuntu", fontSize: 15, color: "#8E8E8E",
      }}>Skip</div>

      <div style={{
        position: "absolute", left: 0, right: 0, top: 150,
        display: "flex", flexDirection: "column", alignItems: "center",
      }}>
        <div style={{
          width: 120, height: 120, borderRadius: 28,
          background: "linear-gradient(135deg, #0097DD 0%, #00B6FF 100%)",
          display: "flex", alignItems: "center", justifyContent: "center",
          color: "#fff", fontFamily: "Ubuntu", fontWeight: 500, fontSize: 52,
          boxShadow: "0 16px 36px rgba(0,151,221,0.30)",
        }}>⌘</div>
        <div style={{ marginTop: 28, fontFamily: "Ubuntu", fontWeight: 500, fontSize: 30, color: "#000", letterSpacing: "-0.01em", textAlign: "center", padding: "0 40px" }}>
          Bring your own key.
        </div>
        <div style={{ marginTop: 10, fontFamily: "Ubuntu", fontSize: 16, color: "#555", textAlign: "center", padding: "0 40px", lineHeight: 1.4 }}>
          Pay providers directly. No middlemen, no markup.
        </div>
      </div>

      <div style={{ position: "absolute", left: 24, right: 24, top: 480, display: "flex", flexDirection: "column", gap: 16 }}>
        {[
          { i: "🔒", t: "Stays on device", d: "Keys live in your iOS keychain. Never sent to us." },
          { i: "⚡", t: "Any provider", d: "OpenAI, Anthropic, Qwen, Mistral, Google, or your own endpoint." },
          { i: "💰", t: "Pay-as-you-go", d: "Use the providers' rates directly. No subscription." },
        ].map((b, i) => (
          <div key={i} style={{ display: "flex", gap: 14, alignItems: "flex-start" }}>
            <div style={{
              width: 40, height: 40, borderRadius: 12, background: "#EAF6FD",
              display: "flex", alignItems: "center", justifyContent: "center", fontSize: 18,
            }}>{b.i}</div>
            <div style={{ flex: 1 }}>
              <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000" }}>{b.t}</div>
              <div style={{ fontFamily: "Ubuntu", fontSize: 13, color: "#8E8E8E", marginTop: 2, lineHeight: 1.4 }}>{b.d}</div>
            </div>
          </div>
        ))}
      </div>

      <div style={{
        position: "absolute", left: 20, right: 20, bottom: 50,
        height: 56, borderRadius: 28,
        background: "#0097DD", color: "#fff",
        display: "flex", alignItems: "center", justifyContent: "center",
        fontFamily: "Ubuntu", fontWeight: 500, fontSize: 17,
        boxShadow: "0 8px 24px rgba(0,151,221,0.35)",
      }}>Get started</div>
      {/* dots */}
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 24, display: "flex", justifyContent: "center", gap: 6 }}>
        <div style={{ width: 24, height: 6, borderRadius: 3, background: "#0097DD" }} />
        <div style={{ width: 6, height: 6, borderRadius: 3, background: "#D9D9D9" }} />
        <div style={{ width: 6, height: 6, borderRadius: 3, background: "#D9D9D9" }} />
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 2. First-run key setup
function FirstKey() {
  return (
    <Frame>
      <StatusBar />
      <div style={{
        position: "absolute", left: 0, right: 0, top: 64,
        textAlign: "center", fontFamily: "Ubuntu", fontSize: 13, color: "#8E8E8E",
      }}>Step 2 of 2</div>

      <div style={{ position: "absolute", left: 24, right: 24, top: 110 }}>
        <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 26, color: "#000", letterSpacing: "-0.01em" }}>
          Add your first key.
        </div>
        <div style={{ marginTop: 10, fontFamily: "Ubuntu", fontSize: 15, color: "#555", lineHeight: 1.4 }}>
          You can add more later in Settings. Pick a provider you already have an account with.
        </div>
      </div>

      <div style={{ position: "absolute", left: 24, right: 24, top: 240, display: "flex", flexDirection: "column", gap: 10 }}>
        {[
          { name: "OpenAI", color: "#10A37F", letter: "O", note: "Most popular" },
          { name: "Anthropic", color: "#CC785C", letter: "A", note: "Claude models" },
          { name: "Qwen", color: "#615CED", letter: "Q", note: "Free tier available" },
          { name: "Google", color: "#4285F4", letter: "G", note: "Gemini" },
          { name: "Custom endpoint", color: "#8E8E8E", letter: "+", note: "Bring any URL" },
        ].map(p => (
          <div key={p.name} style={{
            background: "#fff", borderRadius: 16, padding: "14px 16px",
            display: "flex", alignItems: "center", gap: 14,
            boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
          }}>
            <div style={{
              width: 40, height: 40, borderRadius: 11, background: p.color,
              display: "flex", alignItems: "center", justifyContent: "center",
              color: "#fff", fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16,
            }}>{p.letter}</div>
            <div style={{ flex: 1 }}>
              <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000" }}>{p.name}</div>
              <div style={{ fontSize: 12, color: "#8E8E8E", marginTop: 2 }}>{p.note}</div>
            </div>
            <Icon name="chevronRight" size={22} color="#8E8E8E" />
          </div>
        ))}
      </div>

      <div style={{
        position: "absolute", left: 20, right: 20, bottom: 50,
        textAlign: "center",
        fontFamily: "Ubuntu", fontSize: 14, color: "#0097DD", fontWeight: 500,
      }}>I'll do this later</div>
      <HomeIndicator />
    </Frame>
  );
}

// 3. Active chat — long conversation
function ActiveChat() {
  return (
    <Frame>
      <StatusBar />
      {/* compact top bar w/ chat title */}
      <div style={{
        position: "absolute", left: 0, right: 0, top: 54, height: 60,
        display: "flex", alignItems: "center", padding: "0 16px",
        background: "#F0F0F0",
      }}>
        <div style={{ position: "absolute", left: 16 }}>
          <Icon name="menu" size={28} />
        </div>
        <div style={{ position: "absolute", left: 0, right: 0, textAlign: "center" }}>
          <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000" }}>Linux Python Alias…</div>
          <div style={{ fontFamily: "Ubuntu", fontSize: 11, color: "#8E8E8E", marginTop: 2 }}>Qwen Code Flash</div>
        </div>
        <div style={{ position: "absolute", right: 16 }}>
          <Icon name="settings" size={28} />
        </div>
      </div>

      {/* messages */}
      <div style={{ position: "absolute", left: 0, right: 0, top: 120, bottom: 169, padding: "10px 16px", overflowY: "auto" }}>
        {/*
          SCROLL BEHAVIOR

          Auto-scroll fires the moment the user sends a message — do not wait
          for the AI reply. Behavior is then governed by a single rule:

            The TOP of the latest user message should sit at the TOP of the
            viewport, UNLESS doing so would push the AI reply's bottom past
            the viewport's bottom — in which case pin the AI reply's BOTTOM
            to the viewport's BOTTOM instead (the user message scrolls off
            the top).

          The three cases this produces:

            1. Just sent (no reply yet): user-msg top = viewport top.
               Blank space may sit below it.
            2. User msg + full AI reply fit in the viewport: auto-scroll
               lands with the user-msg top at the viewport top (blank space
               below the AI is allowed). The user can also manually scroll
               DOWN until the user-msg bubble's top exactly touches the
               viewport's top — and no further. They cannot drag past that
               point to reveal extra blank space below the AI reply.
            3. User msg + AI reply are taller than the viewport: AI reply's
               bottom = viewport bottom; the user message has scrolled up
               and partially or fully off-screen. No blank space below.
          
          This ensures the user message is always visible and easily referenced,
          while maximizing the visible portion of the AI reply.
          It also prevents the common issue of over-scrolling
          where the user drags the conversation too far up and loses sight of 
          their latest message.
        */}
        <div style={{ textAlign: "center", fontSize: 11, color: "#8E8E8E", margin: "8px 0 16px", letterSpacing: "0.04em" }}>TODAY · 10:34</div>

        <div style={{ display: "flex", justifyContent: "flex-end", marginBottom: 10 }}>
          <div style={{
            maxWidth: 280, background: "#0097DD", color: "#fff",
            padding: "10px 14px", borderRadius: "18px 18px 4px 18px",
            fontSize: 15, lineHeight: 1.4,
          }}>How do I make python3 the default on Ubuntu 22?</div>
        </div>

        <div style={{ display: "flex", marginBottom: 6 }}>
          <div style={{
            maxWidth: 320, background: "#fff", color: "#000",
            padding: "12px 14px", borderRadius: "18px 18px 18px 4px",
            fontSize: 15, lineHeight: 1.45,
            boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
          }}>
            Use update-alternatives — it's the cleanest way:
            <div style={{
              marginTop: 10, padding: "10px 12px",
              background: "#1A1A1C", color: "#E8E8E8", borderRadius: 10,
              fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace",
              fontSize: 12, lineHeight: 1.5,
            }}>
              <div><span style={{ color: "#7BA0FF" }}>sudo</span> update-alternatives \</div>
              <div>&nbsp;&nbsp;--install /usr/bin/python python \</div>
              <div>&nbsp;&nbsp;/usr/bin/python3 <span style={{ color: "#FFB86C" }}>10</span></div>
            </div>
            <div style={{ marginTop: 8 }}>Run that, then verify with <span style={{ fontFamily: "ui-monospace, monospace", fontSize: 13, background: "#F0F0F0", padding: "1px 5px", borderRadius: 4 }}>python --version</span>.</div>
          </div>
        </div>

        {/* assistant footer w/ actions */}
        <div style={{
          display: "flex", gap: 14, paddingLeft: 4, marginBottom: 14,
          fontSize: 12, color: "#8E8E8E",
        }}>
          <span>👍</span><span>👎</span><span>⎘ Copy</span><span>↻ Retry</span>
        </div>

        <div style={{ display: "flex", justifyContent: "flex-end", marginBottom: 10 }}>
          <div style={{
            maxWidth: 280, background: "#0097DD", color: "#fff",
            padding: "10px 14px", borderRadius: "18px 18px 4px 18px",
            fontSize: 15, lineHeight: 1.4,
          }}>nice — and to undo?</div>
        </div>

        {/* streaming bubble */}
        <div style={{ display: "flex" }}>
          <div style={{
            background: "#fff", color: "#000",
            padding: "12px 14px", borderRadius: "18px 18px 18px 4px",
            fontSize: 15, lineHeight: 1.45,
            boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
          }}>
            Run the same command with <span style={{ fontFamily: "ui-monospace, monospace", fontSize: 13, background: "#F0F0F0", padding: "1px 5px", borderRadius: 4 }}>--remove</span> instead, like
            <span style={{
              display: "inline-block", width: 8, height: 16, marginLeft: 4, verticalAlign: "-3px",
              background: "#0097DD", borderRadius: 2,
              animation: "byok-blink 1s steps(2) infinite",
            }} />
          </div>
        </div>
      </div>

      {/* composer */}
      {/*
        FOCUS BEHAVIOR:
        Revoke focus from the composer immediately after a message is sent to dismiss the keyboard and maximize the reading area.
      */}
      <Composer top={705} />
      <HomeIndicator />
    </Frame>
  );
}

// 4. Model picker bottom sheet
function ModelPicker() {
  return (
    <Frame>
      <StatusBar />
      <TopBar />
      <EmptyHero />
      <Composer />

      {/* dim */}
      <div style={{ position: "absolute", inset: 0, background: "rgba(0,0,0,0.5)" }} />

      <div style={{
        position: "absolute", left: 0, right: 0, bottom: 0,
        background: "#fff", borderRadius: "20px 20px 0 0",
        paddingBottom: 32,
        boxShadow: "0 -8px 30px rgba(0,0,0,0.25)",
      }}>
        <div style={{ width: 60, height: 5, borderRadius: 5, background: "#D9D9D9", margin: "10px auto 14px" }} />
        <div style={{ padding: "0 20px 12px", display: "flex", alignItems: "center", justifyContent: "space-between" }}>
          <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 18, color: "#000" }}>Choose a model</div>
          <div style={{ fontFamily: "Ubuntu", fontSize: 14, color: "#0097DD", fontWeight: 500 }}>Manage</div>
        </div>

        {[
          { name: "Qwen Code Flash", provider: "Qwen", color: "#615CED", letter: "Q", price: "$0.30 / 1M tokens", selected: true, badge: "FAST" },
          { name: "Claude 3.5 Sonnet", provider: "Anthropic", color: "#CC785C", letter: "A", price: "$3.00 / 1M tokens", badge: "SMART" },
          { name: "GPT-4o", provider: "OpenAI", color: "#10A37F", letter: "O", price: "$2.50 / 1M tokens" },
          { name: "GPT-4o mini", provider: "OpenAI", color: "#10A37F", letter: "O", price: "$0.15 / 1M tokens", badge: "FAST" },
          { name: "Qwen 2.5 Coder", provider: "Qwen", color: "#615CED", letter: "Q", price: "$0.20 / 1M tokens" },
        ].map((m, i) => (
          <div key={i} style={{
            display: "flex", alignItems: "center", gap: 14,
            padding: "12px 20px",
            background: m.selected ? "#EAF6FD" : "transparent",
          }}>
            <div style={{
              width: 38, height: 38, borderRadius: 10, background: m.color,
              display: "flex", alignItems: "center", justifyContent: "center",
              color: "#fff", fontWeight: 500, fontSize: 16,
            }}>{m.letter}</div>
            <div style={{ flex: 1 }}>
              <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
                <span style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 15, color: "#000" }}>{m.name}</span>
                {m.badge && <span style={{
                  fontSize: 10, fontWeight: 500, padding: "2px 6px", borderRadius: 6,
                  background: m.badge === "FAST" ? "#FFF4D6" : "#E5F0FF",
                  color: m.badge === "FAST" ? "#9A6E00" : "#1F4FB3",
                }}>{m.badge}</span>}
              </div>
              <div style={{ fontSize: 12, color: "#8E8E8E", marginTop: 2 }}>{m.provider} · {m.price}</div>
            </div>
            {m.selected && (
              <div style={{
                width: 24, height: 24, borderRadius: 12, background: "#0097DD",
                display: "flex", alignItems: "center", justifyContent: "center",
                color: "#fff", fontSize: 14,
              }}>✓</div>
            )}
          </div>
        ))}
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 5. Attach sheet
function AttachSheet() {
  return (
    <Frame>
      <StatusBar />
      <TopBar />
      <EmptyHero />
      <Composer />
      <div style={{ position: "absolute", inset: 0, background: "rgba(0,0,0,0.5)" }} />
      <div style={{
        position: "absolute", left: 0, right: 0, bottom: 0,
        background: "#fff", borderRadius: "20px 20px 0 0",
        paddingBottom: 32,
        boxShadow: "0 -8px 30px rgba(0,0,0,0.25)",
      }}>
        <div style={{ width: 60, height: 5, borderRadius: 5, background: "#D9D9D9", margin: "10px auto 14px" }} />
        <div style={{ padding: "0 20px 16px", fontFamily: "Ubuntu", fontWeight: 500, fontSize: 18, color: "#000" }}>Attach</div>
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr 1fr", gap: 12, padding: "0 20px 14px" }}>
          {[
            { i: "📷", l: "Camera" },
            { i: "🖼", l: "Photo" },
            { i: "📄", l: "File" },
            { i: "📋", l: "Clipboard" },
          ].map((it, i) => (
            <div key={i} style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 8 }}>
              <div style={{
                width: 56, height: 56, borderRadius: 16, background: "#F0F0F0",
                display: "flex", alignItems: "center", justifyContent: "center", fontSize: 24,
              }}>{it.i}</div>
              <span style={{ fontSize: 12, color: "#000" }}>{it.l}</span>
            </div>
          ))}
        </div>
        <div style={{ height: 1, background: "#F0F0F0", margin: "8px 20px" }} />
        <div style={{ padding: "8px 0" }}>
          {[
            { i: "edit", l: "Continue from clipboard", s: "Paste 1.2k characters" },
            { i: "chat", l: "Reply with template", s: "Choose from saved prompts" },
            { i: "settings", l: "Use a tool", s: "Web search, code interpreter…" },
          ].map((it, i) => (
            <div key={i} style={{ display: "flex", alignItems: "center", gap: 14, padding: "12px 20px" }}>
              <div style={{
                width: 36, height: 36, borderRadius: 10, background: "#EAF6FD",
                display: "flex", alignItems: "center", justifyContent: "center",
              }}><Icon name={it.i} size={20} color="#0097DD" /></div>
              <div style={{ flex: 1 }}>
                <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 15, color: "#000" }}>{it.l}</div>
                <div style={{ fontSize: 12, color: "#8E8E8E", marginTop: 2 }}>{it.s}</div>
              </div>
            </div>
          ))}
        </div>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 6. No-key error state
function NoKey() {
  return (
    <Frame>
      <StatusBar />
      <TopBar />
      <div style={{ position: "absolute", left: 0, right: 0, top: 280, display: "flex", flexDirection: "column", alignItems: "center", padding: "0 36px", textAlign: "center" }}>
        <div style={{
          width: 84, height: 84, borderRadius: 22, background: "#FDEAEA",
          display: "flex", alignItems: "center", justifyContent: "center", fontSize: 38,
        }}>🔑</div>
        <div style={{ marginTop: 22, fontFamily: "Ubuntu", fontWeight: 500, fontSize: 22, color: "#000" }}>
          No key for this model
        </div>
        <div style={{ marginTop: 10, fontFamily: "Ubuntu", fontSize: 14, color: "#555", lineHeight: 1.5 }}>
          Qwen Code Flash needs a Qwen API key. Add one to start chatting — it takes about a minute.
        </div>
      </div>

      <div style={{ position: "absolute", left: 24, right: 24, bottom: 240, display: "flex", flexDirection: "column", gap: 10 }}>
        <div style={{
          height: 52, borderRadius: 26, background: "#0097DD", color: "#fff",
          display: "flex", alignItems: "center", justifyContent: "center", gap: 8,
          fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16,
          boxShadow: "0 8px 20px rgba(0,151,221,0.30)",
        }}>
          <Icon name="plus" size={20} color="#fff" /> Add Qwen key
        </div>
        <div style={{
          height: 52, borderRadius: 26, background: "#fff", border: "1px solid #ECECEC",
          display: "flex", alignItems: "center", justifyContent: "center",
          fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000",
        }}>Switch model</div>
      </div>

      <Composer placeholderColor="#C8C8C8" />
      <HomeIndicator />
    </Frame>
  );
}

window.__BYOK_EXTRA_SCREENS__ = { Onboarding, FirstKey, ActiveChat, ModelPicker, AttachSheet, NoKey };
