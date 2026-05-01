// BYOK Settings screens — added as new artboards.
// Uses palette + Frame + StatusBar + HomeIndicator + Icon already in scope from screens.jsx
// (loaded together so global components are available).

function SettingsHeader({ title, onBack = true }) {
  return (
    <>
      <div style={{
        position: "absolute", left: 0, right: 0, top: 54, height: 60,
        display: "flex", alignItems: "center", padding: "0 20px",
      }}>
        {onBack && (
          <div style={{
            width: 36, height: 36, borderRadius: 18,
            display: "flex", alignItems: "center", justifyContent: "center",
            transform: "rotate(180deg)",
          }}>
            <Icon name="chevronRight" size={28} color="#000" />
          </div>
        )}
        <span style={{
          position: "absolute", left: 0, right: 0, textAlign: "center",
          fontFamily: "Ubuntu", fontWeight: 500, fontSize: 22, color: "#000",
        }}>{title}</span>
      </div>
    </>
  );
}

function SettingsRow({ icon, label, value, danger, last, top }) {
  return (
    <div style={{
      position: "relative",
      display: "flex", alignItems: "center", gap: 14,
      padding: "16px 20px",
      background: "#FFFFFF",
      borderBottom: last ? "none" : "1px solid #F0F0F0",
    }}>
      {icon && (
        <div style={{
          width: 32, height: 32, borderRadius: 8,
          background: danger ? "#FDEAEA" : "#EAF6FD",
          display: "flex", alignItems: "center", justifyContent: "center",
        }}>
          <Icon name={icon} size={20} color={danger ? "#D24545" : "#0097DD"} />
        </div>
      )}
      <span style={{
        flex: 1, fontFamily: "Ubuntu", fontSize: 17,
        color: danger ? "#D24545" : "#000", fontWeight: 400,
      }}>{label}</span>
      {value && (
        <span style={{ fontSize: 15, color: "#8E8E8E" }}>{value}</span>
      )}
      <Icon name="chevronRight" size={22} color="#8E8E8E" />
    </div>
  );
}

function Card({ children, style }) {
  return (
    <div style={{
      borderRadius: 16, background: "#FFFFFF", overflow: "hidden",
      boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
      ...style,
    }}>{children}</div>
  );
}

function SectionLabel({ children }) {
  return (
    <div style={{
      fontFamily: "Ubuntu", fontSize: 13, fontWeight: 500,
      color: "#8E8E8E", letterSpacing: "0.06em",
      textTransform: "uppercase",
      padding: "20px 24px 8px",
    }}>{children}</div>
  );
}

// 1. Settings index
function SettingsIndex() {
  return (
    <Frame>
      <StatusBar />
      <SettingsHeader title="Settings" />
      <div style={{ position: "absolute", left: 16, right: 16, top: 130, bottom: 40, overflow: "hidden" }}>
        {/* profile-like header card */}
        <Card style={{ padding: 18, display: "flex", alignItems: "center", gap: 14 }}>
          <div style={{
            width: 56, height: 56, borderRadius: 16,
            background: "linear-gradient(135deg, #0097DD 0%, #00B6FF 100%)",
            display: "flex", alignItems: "center", justifyContent: "center",
            color: "#fff", fontFamily: "Ubuntu", fontWeight: 500, fontSize: 24,
            boxShadow: "0 8px 18px rgba(0,151,221,0.25)",
          }}>⌘</div>
          <div style={{ flex: 1 }}>
            <div style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 18, color: "#000" }}>Local device</div>
            <div style={{ fontFamily: "Ubuntu", fontSize: 13, color: "#8E8E8E", marginTop: 2 }}>3 keys · 7 models available</div>
          </div>
        </Card>

        <SectionLabel>Models &amp; Keys</SectionLabel>
        <Card>
          <SettingsRow icon="settings" label="API Keys" value="3" />
          <SettingsRow icon="chat" label="Models" value="Qwen Code Fl..." />
          <SettingsRow icon="edit" label="System prompt" last />
        </Card>

        <SectionLabel>App</SectionLabel>
        <Card>
          <SettingsRow icon="chatDashed" label="Appearance" value="Light" />
          <SettingsRow icon="attach" label="Data &amp; storage" />
          <SettingsRow icon="menu" label="About" last />
        </Card>

        <SectionLabel>Danger zone</SectionLabel>
        <Card>
          <SettingsRow icon="trash" label="Clear all chats" danger last />
        </Card>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 2. API Keys list — the marquee BYOK screen
function ProviderDot({ color, letter }) {
  return (
    <div style={{
      width: 36, height: 36, borderRadius: 10, background: color,
      display: "flex", alignItems: "center", justifyContent: "center",
      color: "#fff", fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16,
    }}>{letter}</div>
  );
}

function KeyRow({ provider, color, letter, masked, status, models, last }) {
  return (
    <div style={{
      display: "flex", alignItems: "center", gap: 14,
      padding: "14px 18px",
      borderBottom: last ? "none" : "1px solid #F0F0F0",
    }}>
      <ProviderDot color={color} letter={letter} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
          <span style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000" }}>{provider}</span>
          <span style={{
            fontSize: 11, fontWeight: 500,
            padding: "2px 8px", borderRadius: 8,
            background: status === "active" ? "#E5F6EC" : status === "error" ? "#FDEAEA" : "#F0F0F0",
            color: status === "active" ? "#1F8A4E" : status === "error" ? "#D24545" : "#8E8E8E",
          }}>{status === "active" ? "Active" : status === "error" ? "Invalid" : "Idle"}</span>
        </div>
        <div style={{
          fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace",
          fontSize: 13, color: "#8E8E8E", marginTop: 4,
          whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis",
        }}>{masked}</div>
        <div style={{ fontSize: 12, color: "#8E8E8E", marginTop: 3 }}>{models} models</div>
      </div>
      <Icon name="chevronRight" size={22} color="#8E8E8E" />
    </div>
  );
}

function APIKeys() {
  return (
    <Frame>
      <StatusBar />
      <SettingsHeader title="API Keys" />
      <div style={{ position: "absolute", left: 16, right: 16, top: 130 }}>
        <div style={{
          padding: "12px 14px", borderRadius: 12,
          background: "#EAF6FD", color: "#0070A8",
          fontFamily: "Ubuntu", fontSize: 13, lineHeight: 1.4,
          display: "flex", gap: 10,
        }}>
          <div style={{ fontSize: 16 }}>🔒</div>
          <div>Keys are stored in your device keychain. They never leave this phone.</div>
        </div>

        <div style={{ marginTop: 18 }}>
          <Card>
            <KeyRow provider="OpenAI" color="#10A37F" letter="O" masked="sk-•••••••••••••••••••3hQa" status="active" models={6} />
            <KeyRow provider="Anthropic" color="#CC785C" letter="A" masked="sk-ant-•••••••••••••••••••wK7" status="active" models={4} />
            <KeyRow provider="Qwen" color="#615CED" letter="Q" masked="qw-•••••••••••••••••••L8m" status="active" models={5} />
            <KeyRow provider="Mistral" color="#FA520F" letter="M" masked="ms-•••••••••••••••••••9pE" status="error" models={0} />
            <KeyRow provider="Google" color="#4285F4" letter="G" masked="Not configured" status="idle" models={0} last />
          </Card>
        </div>
      </div>

      {/* sticky add button */}
      <div style={{
        position: "absolute", left: 20, right: 20, bottom: 32,
        height: 56, borderRadius: 28,
        background: "#0097DD", color: "#fff",
        display: "flex", alignItems: "center", justifyContent: "center", gap: 8,
        boxShadow: "0 8px 24px rgba(0,151,221,0.35)",
        fontFamily: "Ubuntu", fontWeight: 500, fontSize: 17,
      }}>
        <Icon name="plus" size={22} color="#fff" />
        Add a key
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 3. Add key form
function AddKey() {
  const providers = [
    { name: "OpenAI", color: "#10A37F", letter: "O", selected: false },
    { name: "Anthropic", color: "#CC785C", letter: "A", selected: true },
    { name: "Qwen", color: "#615CED", letter: "Q" },
    { name: "Mistral", color: "#FA520F", letter: "M" },
    { name: "Google", color: "#4285F4", letter: "G" },
    { name: "Groq", color: "#F55036", letter: "Gr" },
    { name: "xAI", color: "#000000", letter: "x" },
    { name: "Custom", color: "#8E8E8E", letter: "+" },
  ];
  return (
    <Frame>
      <StatusBar />
      <SettingsHeader title="Add a key" />
      <div style={{ position: "absolute", left: 20, right: 20, top: 130 }}>
        <div style={{ fontFamily: "Ubuntu", fontSize: 13, fontWeight: 500, color: "#8E8E8E", textTransform: "uppercase", letterSpacing: "0.06em", marginBottom: 12 }}>
          Provider
        </div>
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr 1fr", gap: 10 }}>
          {providers.map(p => (
            <div key={p.name} style={{
              aspectRatio: "1",
              borderRadius: 14,
              background: "#fff",
              border: p.selected ? "2px solid #0097DD" : "1px solid #ECECEC",
              display: "flex", flexDirection: "column",
              alignItems: "center", justifyContent: "center", gap: 6,
              boxShadow: p.selected ? "0 4px 14px rgba(0,151,221,0.18)" : "none",
            }}>
              <div style={{
                width: 32, height: 32, borderRadius: 9, background: p.color,
                display: "flex", alignItems: "center", justifyContent: "center",
                color: "#fff", fontFamily: "Ubuntu", fontWeight: 500, fontSize: 14,
              }}>{p.letter}</div>
              <div style={{ fontFamily: "Ubuntu", fontSize: 11, color: "#000" }}>{p.name}</div>
            </div>
          ))}
        </div>

        <div style={{ marginTop: 24, fontFamily: "Ubuntu", fontSize: 13, fontWeight: 500, color: "#8E8E8E", textTransform: "uppercase", letterSpacing: "0.06em", marginBottom: 8 }}>
          API Key
        </div>
        <div style={{
          background: "#fff", borderRadius: 14, padding: "14px 16px",
          border: "1px solid #ECECEC",
          display: "flex", alignItems: "center", gap: 10,
        }}>
          <div style={{
            flex: 1,
            fontFamily: "ui-monospace, SFMono-Regular, Menlo, monospace",
            fontSize: 14, color: "#000",
          }}>sk-ant-api03-Ux9Q<span style={{ display: "inline-block", width: 2, height: 16, background: "#0097DD", verticalAlign: "-2px", marginLeft: 1, animation: "byok-blink 1s steps(2) infinite" }} /></div>
          <div style={{ fontSize: 13, color: "#0097DD", fontWeight: 500 }}>Paste</div>
        </div>
        <div style={{ fontSize: 12, color: "#8E8E8E", marginTop: 8, lineHeight: 1.4 }}>
          Find this in console.anthropic.com → Settings → API Keys.
        </div>

        <div style={{ marginTop: 24, fontFamily: "Ubuntu", fontSize: 13, fontWeight: 500, color: "#8E8E8E", textTransform: "uppercase", letterSpacing: "0.06em", marginBottom: 8 }}>
          Label (optional)
        </div>
        <div style={{
          background: "#fff", borderRadius: 14, padding: "14px 16px",
          border: "1px solid #ECECEC",
          fontFamily: "Ubuntu", fontSize: 16, color: "#8E8E8E",
        }}>Personal · main account</div>
      </div>

      <div style={{
        position: "absolute", left: 20, right: 20, bottom: 32,
        display: "flex", gap: 10,
      }}>
        <div style={{
          flex: 1, height: 52, borderRadius: 26,
          background: "#fff", border: "1px solid #ECECEC",
          display: "flex", alignItems: "center", justifyContent: "center",
          fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16, color: "#000",
        }}>Test</div>
        <div style={{
          flex: 2, height: 52, borderRadius: 26,
          background: "#0097DD", color: "#fff",
          display: "flex", alignItems: "center", justifyContent: "center",
          fontFamily: "Ubuntu", fontWeight: 500, fontSize: 16,
          boxShadow: "0 8px 20px rgba(0,151,221,0.30)",
        }}>Save key</div>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 4. Models — toggleable list with default badge
function ModelRow({ name, provider, color, letter, on, isDefault, last }) {
  return (
    <div style={{
      display: "flex", alignItems: "center", gap: 14,
      padding: "14px 18px",
      borderBottom: last ? "none" : "1px solid #F0F0F0",
    }}>
      <ProviderDot color={color} letter={letter} />
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
          <span style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 15, color: "#000" }}>{name}</span>
          {isDefault && <span style={{
            fontSize: 10, fontWeight: 500, padding: "2px 6px", borderRadius: 6,
            background: "#0097DD", color: "#fff",
          }}>DEFAULT</span>}
        </div>
        <div style={{ fontSize: 12, color: "#8E8E8E", marginTop: 2 }}>{provider}</div>
      </div>
      <div style={{
        width: 44, height: 26, borderRadius: 14,
        background: on ? "#0097DD" : "#E2E2E2",
        position: "relative", transition: "background 0.2s",
      }}>
        <div style={{
          position: "absolute", top: 2, left: on ? 20 : 2,
          width: 22, height: 22, borderRadius: 11, background: "#fff",
          boxShadow: "0 1px 3px rgba(0,0,0,0.2)",
        }} />
      </div>
    </div>
  );
}

function Models() {
  return (
    <Frame>
      <StatusBar />
      <SettingsHeader title="Models" />
      <div style={{ position: "absolute", left: 16, right: 16, top: 130, bottom: 40, overflowY: "auto" }}>
        <SectionLabel>Default for new chats</SectionLabel>
        <Card>
          <ModelRow name="Qwen Code Flash" provider="Qwen · Fast" color="#615CED" letter="Q" on isDefault last />
        </Card>

        <SectionLabel>Available · 7</SectionLabel>
        <Card>
          <ModelRow name="GPT-4o" provider="OpenAI" color="#10A37F" letter="O" on />
          <ModelRow name="GPT-4o mini" provider="OpenAI · Fast" color="#10A37F" letter="O" on />
          <ModelRow name="Claude 3.5 Sonnet" provider="Anthropic" color="#CC785C" letter="A" on />
          <ModelRow name="Claude 3 Haiku" provider="Anthropic · Fast" color="#CC785C" letter="A" />
          <ModelRow name="Qwen 2.5 Coder" provider="Qwen" color="#615CED" letter="Q" on />
          <ModelRow name="Mistral Large" provider="Mistral" color="#FA520F" letter="M" />
          <ModelRow name="Gemini 1.5 Pro" provider="Google" color="#4285F4" letter="G" last />
        </Card>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 5. Appearance
function SwatchRow({ swatches, selected }) {
  return (
    <div style={{ display: "flex", gap: 10, padding: "16px 18px" }}>
      {swatches.map((s, i) => (
        <div key={i} style={{
          width: 44, height: 44, borderRadius: 14,
          background: s,
          border: i === selected ? "3px solid #0097DD" : "1px solid #ECECEC",
          boxSizing: "border-box",
        }} />
      ))}
    </div>
  );
}

function ThemeCard({ label, bg, accent, selected }) {
  return (
    <div style={{
      flex: 1, borderRadius: 16, padding: 12,
      background: "#fff",
      border: selected ? "2px solid #0097DD" : "1px solid #ECECEC",
      boxShadow: selected ? "0 6px 16px rgba(0,151,221,0.18)" : "none",
    }}>
      <div style={{
        height: 86, borderRadius: 10, background: bg, position: "relative", overflow: "hidden",
      }}>
        <div style={{ position: "absolute", left: 8, top: 8, width: 22, height: 6, borderRadius: 3, background: accent, opacity: 0.4 }} />
        <div style={{ position: "absolute", left: 8, top: 22, width: 70, height: 18, borderRadius: 6, background: "rgba(255,255,255,0.9)" }} />
        <div style={{ position: "absolute", right: 8, top: 50, width: 60, height: 22, borderRadius: "8px 8px 2px 8px", background: accent }} />
        <div style={{ position: "absolute", left: 8, top: 60, width: 80, height: 18, borderRadius: "6px 6px 6px 2px", background: "rgba(255,255,255,0.9)" }} />
      </div>
      <div style={{
        marginTop: 10, textAlign: "center",
        fontFamily: "Ubuntu", fontWeight: 500, fontSize: 14, color: "#000",
      }}>{label}</div>
    </div>
  );
}

function Appearance() {
  return (
    <Frame>
      <StatusBar />
      <SettingsHeader title="Appearance" />
      <div style={{ position: "absolute", left: 16, right: 16, top: 130 }}>
        <SectionLabel>Theme</SectionLabel>
        <div style={{ display: "flex", gap: 10 }}>
          <ThemeCard label="Light" bg="#F0F0F0" accent="#0097DD" selected />
          <ThemeCard label="Dark" bg="#1A1A1C" accent="#0097DD" />
          <ThemeCard label="System" bg="linear-gradient(135deg, #F0F0F0 50%, #1A1A1C 50%)" accent="#0097DD" />
        </div>

        <SectionLabel>Accent</SectionLabel>
        <Card>
          <SwatchRow swatches={["#0097DD", "#10A37F", "#CC785C", "#615CED", "#FA520F", "#000000"]} selected={0} />
        </Card>

        <SectionLabel>Text size</SectionLabel>
        <Card>
          <div style={{ padding: "18px 20px", display: "flex", alignItems: "center", gap: 14 }}>
            <span style={{ fontSize: 13, color: "#8E8E8E" }}>A</span>
            <div style={{ flex: 1, height: 4, background: "#ECECEC", borderRadius: 2, position: "relative" }}>
              <div style={{ position: "absolute", left: 0, top: 0, bottom: 0, width: "55%", background: "#0097DD", borderRadius: 2 }} />
              <div style={{
                position: "absolute", left: "55%", top: "50%", transform: "translate(-50%, -50%)",
                width: 22, height: 22, borderRadius: 11, background: "#fff",
                boxShadow: "0 2px 6px rgba(0,0,0,0.2)",
              }} />
            </div>
            <span style={{ fontSize: 22, color: "#8E8E8E" }}>A</span>
          </div>
        </Card>

        <SectionLabel>Chat bubbles</SectionLabel>
        <Card>
          <div style={{ padding: 18, background: "#F7F7F7" }}>
            <div style={{
              display: "flex", justifyContent: "flex-end", marginBottom: 8,
            }}>
              <div style={{
                background: "#0097DD", color: "#fff", padding: "8px 12px",
                borderRadius: "16px 16px 4px 16px", fontSize: 14,
              }}>Hi, how are you?</div>
            </div>
            <div style={{
              background: "#fff", color: "#000", padding: "8px 12px",
              borderRadius: "16px 16px 16px 4px", fontSize: 14,
              display: "inline-block", maxWidth: "70%",
            }}>Doing great — what's up?</div>
          </div>
        </Card>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// 6. About
function About() {
  return (
    <Frame>
      <StatusBar />
      <SettingsHeader title="About" />
      <div style={{ position: "absolute", left: 0, right: 0, top: 150, display: "flex", flexDirection: "column", alignItems: "center" }}>
        <div style={{
          width: 96, height: 96, borderRadius: 24,
          background: "linear-gradient(135deg, #0097DD 0%, #00B6FF 100%)",
          display: "flex", alignItems: "center", justifyContent: "center",
          color: "#fff", fontFamily: "Ubuntu", fontWeight: 500, fontSize: 44,
          boxShadow: "0 12px 30px rgba(0,151,221,0.30)",
        }}>⌘</div>
        <div style={{ marginTop: 18, fontFamily: "Ubuntu", fontWeight: 500, fontSize: 24, color: "#000", letterSpacing: "0.04em" }}>BYOK</div>
        <div style={{ marginTop: 4, fontFamily: "Ubuntu", fontSize: 13, color: "#8E8E8E" }}>Version 1.0.0 · build 142</div>
      </div>

      <div style={{ position: "absolute", left: 16, right: 16, top: 380 }}>
        <Card>
          <SettingsRow icon="chat" label="What's new" />
          <SettingsRow icon="edit" label="Send feedback" />
          <SettingsRow icon="menu" label="Open source licences" />
          <SettingsRow icon="settings" label="Privacy policy" last />
        </Card>

        <div style={{
          marginTop: 28, textAlign: "center",
          fontFamily: "Ubuntu", fontSize: 12, color: "#8E8E8E", lineHeight: 1.5,
        }}>
          Made with care.<br />
          Your keys, your data, your device.
        </div>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// Patch the canvas: re-render with extra Settings section appended.
window.__BYOK_SETTINGS_SCREENS__ = { SettingsIndex, APIKeys, AddKey, Models, Appearance, About };
