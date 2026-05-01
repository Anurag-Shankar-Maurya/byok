// BYOK – screen mocks reconstructed from the Figma source.
// Frame size: 402 × 874 (iPhone 16 Pro logical).
// Type: Ubuntu. Bg: #F0F0F0. Accent: #0097DD. Text: #000 / #555 / #8E8E8E / #949494.

const BYOK_W = 402;
const BYOK_H = 874;

const palette = {
  bg: "#F0F0F0",
  surface: "#FFFFFF",
  surfaceTint: "#F7F7F7",
  text: "#000000",
  textMuted: "#555555",
  textPlaceholder: "#949494",
  textPlaceholderAlt: "#8E8E8E",
  accent: "#0097DD",
  divider: "#D9D9D9",
};

// ────────── tiny shared bits ──────────

function StatusBar() {
  // iOS-ish status bar (improvement: real time + indicators).
  return (
    <div style={{
      position: "absolute", left: 0, top: 0, right: 0, height: 54,
      display: "flex", alignItems: "center", justifyContent: "space-between",
      padding: "16px 32px 0",
      fontFamily: "Ubuntu, system-ui, sans-serif",
      fontWeight: 500, fontSize: 17, color: "#000",
      pointerEvents: "none",
    }}>
      <span>9:41</span>
      <div style={{ display: "flex", alignItems: "center", gap: 6 }}>
        {/* signal */}
        <svg width="18" height="11" viewBox="0 0 18 11" fill="#000">
          <rect x="0" y="7" width="3" height="4" rx="0.6" />
          <rect x="5" y="5" width="3" height="6" rx="0.6" />
          <rect x="10" y="2.5" width="3" height="8.5" rx="0.6" />
          <rect x="15" y="0" width="3" height="11" rx="0.6" />
        </svg>
        {/* wifi */}
        <svg width="16" height="11" viewBox="0 0 16 11" fill="#000">
          <path d="M8 11l2.4-2.4a3.4 3.4 0 0 0-4.8 0L8 11Zm-4-4l1.6 1.6a5.6 5.6 0 0 1 4.8-1.6l1.6-1.6a7.8 7.8 0 0 0-8 0Zm-4-4l1.6 1.6a9.8 9.8 0 0 1 12.8 0L16 3a12 12 0 0 0-16 0Z"/>
        </svg>
        {/* battery */}
        <svg width="27" height="12" viewBox="0 0 27 12" fill="none">
          <rect x="0.5" y="0.5" width="22" height="11" rx="3" stroke="#000" opacity="0.4"/>
          <rect x="2" y="2" width="19" height="8" rx="1.5" fill="#000"/>
          <rect x="24" y="4" width="2" height="4" rx="1" fill="#000" opacity="0.4"/>
        </svg>
      </div>
    </div>
  );
}

function HomeIndicator() {
  return (
    <div style={{
      position: "absolute", left: 0, right: 0, bottom: 8,
      display: "flex", justifyContent: "center", pointerEvents: "none",
    }}>
      <div style={{ width: 134, height: 5, borderRadius: 3, background: "#000" }} />
    </div>
  );
}

// Material icons inlined as SVG paths so we control colour cleanly.
function Icon({ name, size = 30, color = "#000", style }) {
  const paths = {
    menu: <path d="M3.75 22.5h22.5v-2.5H3.75v2.5Zm0-6.25h22.5v-2.5H3.75v2.5Zm0-8.75v2.5h22.5v-2.5H3.75Z" />,
    settings: (
      <path d="m12.06 27.5-.5-3.83a8.27 8.27 0 0 1-1.4-.66 12 12 0 0 1-1.27-.94l-3.55 1.5L2 18.4l3.1-2.36a4.6 4.6 0 0 1-.07-.78v-1.55c0-.26.02-.52.07-.78L2 10.6l3.34-5.16 3.55 1.5a13 13 0 0 1 1.28-.94 8 8 0 0 1 1.4-.66l.5-3.83h6.7l.5 3.83a8.4 8.4 0 0 1 1.4.66c.45.28.87.6 1.27.94l3.55-1.5L28.83 10.6l-3.1 2.34c.05.27.07.53.07.79v1.55c0 .26-.03.52-.08.78L28.83 18.4l-3.34 5.16-3.55-1.5a12 12 0 0 1-1.27.94 8 8 0 0 1-1.4.66l-.5 3.83h-6.7Zm3.4-8.6a3.9 3.9 0 1 0 0-7.8 3.9 3.9 0 0 0 0 7.8Z"/>
    ),
    chatDashed: (
      <path d="M2.5 27.5V5a2.4 2.4 0 0 1 2.5-2.5h20A2.4 2.4 0 0 1 27.5 5v15a2.4 2.4 0 0 1-2.5 2.5H7.5L2.5 27.5Zm5-10h7.5V15h-7.5v2.5Zm0-3.75h15v-2.5h-15v2.5Zm0-3.75h15v-2.5h-15v2.5Z"/>
    ),
    chat: (
      <path d="M2.5 27.5V5A2.4 2.4 0 0 1 5 2.5h20A2.4 2.4 0 0 1 27.5 5v15a2.4 2.4 0 0 1-2.5 2.5H7.5L2.5 27.5Zm5-10h10V15h-10v2.5Zm0-3.75h15v-2.5h-15v2.5Zm0-3.75h15v-2.5h-15v2.5Z"/>
    ),
    attach: <path d="M19.06 23.75c-1.95 0-3.6-.68-4.97-2.03A6.79 6.79 0 0 1 12.06 16.78V6.25a4.34 4.34 0 0 1 1.31-3.19A4.34 4.34 0 0 1 16.56 1.75c1.25 0 2.31.44 3.19 1.31a4.34 4.34 0 0 1 1.31 3.19V15.94c0 .85-.3 1.58-.88 2.16a3 3 0 0 1-2.18 .87c-.85 0-1.58-.3-2.16-.87a2.94 2.94 0 0 1-.88-2.16V6.25h2.13V15.94c0 .27.09.5.27.69.18.18.4.27.69.27.27 0 .5-.09.69-.27a.94.94 0 0 0 .27-.69V6.25c0-.66-.23-1.22-.7-1.69a2.3 2.3 0 0 0-1.69-.7c-.66 0-1.22.23-1.69.7a2.3 2.3 0 0 0-.7 1.69V16.78c0 1.36.48 2.52 1.44 3.48a4.74 4.74 0 0 0 3.48 1.44 4.7 4.7 0 0 0 3.45-1.44 4.74 4.74 0 0 0 1.44-3.48V6.25h2.13V16.78c0 1.95-.67 3.6-2.02 4.94a6.7 6.7 0 0 1-4.94 2.03Z"/>,
    send: <path d="M5 25V5l22.5 10L5 25Zm2.5-3.75 12.5-5L7.5 11.25l1.13 4.38L13.75 16.5 8.63 17.38 7.5 21.25Z"/>,
    chevronDown: <path d="M15 18.94 7.5 11.44l1.78-1.78L15 15.4l5.72-5.72 1.78 1.78L15 18.94Z"/>,
    chevronRight: <path d="m12 22 8-7-8-7-1.78 1.78L16.4 15l-6.18 5.22L12 22Z"/>,
    plus: <path d="M15 22.5a1.46 1.46 0 0 1-1.5-1.5v-4.5h-4.5a1.46 1.46 0 0 1-1.5-1.5 1.46 1.46 0 0 1 1.5-1.5h4.5v-4.5a1.46 1.46 0 0 1 1.5-1.5 1.46 1.46 0 0 1 1.5 1.5v4.5h4.5a1.46 1.46 0 0 1 1.5 1.5 1.46 1.46 0 0 1-1.5 1.5h-4.5v4.5a1.46 1.46 0 0 1-1.5 1.5Z"/>,
    pin: <path d="M19 14V6h1V4H10v2h1v8l-2 2v2h5.2v6h1.6v-6H21v-2l-2-2Z"/>,
    search: <path d="M23.05 24.5 16.55 18a5.4 5.4 0 0 1-1.69.99 5.93 5.93 0 0 1-2.06.36 5.84 5.84 0 0 1-4.3-1.74 5.84 5.84 0 0 1-1.75-4.3 5.84 5.84 0 0 1 1.75-4.3 5.84 5.84 0 0 1 4.3-1.75c1.69 0 3.13.58 4.3 1.74a5.84 5.84 0 0 1 1.74 4.31c0 .73-.12 1.42-.35 2.06A5.4 5.4 0 0 1 17.5 17l6.5 6.5-1 1Zm-10.25-6.6a3.9 3.9 0 0 0 2.86-1.18 3.9 3.9 0 0 0 1.19-2.86 3.9 3.9 0 0 0-1.19-2.86A3.9 3.9 0 0 0 12.8 9.81a3.9 3.9 0 0 0-2.86 1.19 3.9 3.9 0 0 0-1.18 2.86c0 1.13.4 2.08 1.18 2.86a3.9 3.9 0 0 0 2.86 1.18Z"/>,
    edit: <path d="M5 25h2.13L20.6 11.5l-2.13-2.13L5 22.85V25Zm17.27-15.6-3.65-3.6 1.85-1.85a1.5 1.5 0 0 1 2.12 0l1.5 1.5a1.5 1.5 0 0 1 0 2.12l-1.83 1.83Z"/>,
    trash: <path d="M9 25.5c-.69 0-1.28-.25-1.77-.73a2.4 2.4 0 0 1-.73-1.77V7.5H5V5.5h6V4.5h8v1h6v2h-1.5v15.5c0 .69-.25 1.28-.73 1.77A2.4 2.4 0 0 1 21 25.5H9Zm3.5-3.75h2V10.5h-2v11.25Zm3 0h2V10.5h-2v11.25Z"/>,
  };
  return (
    <div style={{ width: size, height: size, ...style }}>
      <svg viewBox="0 0 30 30" width={size} height={size} fill={color} style={{ display: "block" }}>
        {paths[name]}
      </svg>
    </div>
  );
}

// ────────── 1. Splash ──────────

function Splash() {
  // Original placed a 200×200 PNG ("Code Gems") asset which isn't preserved in
  // the export. Replacing with the obvious BYOK monogram lockup.
  return (
    <Frame>
      <StatusBar />
      <div style={{
        position: "absolute", left: 0, right: 0, top: 337, height: 200,
        display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center",
      }}>
        <div style={{
          width: 140, height: 140, borderRadius: 32,
          background: `linear-gradient(135deg, ${palette.accent} 0%, #00B6FF 100%)`,
          display: "flex", alignItems: "center", justifyContent: "center",
          boxShadow: "0 10px 30px rgba(0,151,221,0.30)",
          fontFamily: "Ubuntu", fontWeight: 500, fontSize: 56, color: "#fff",
          letterSpacing: "-0.02em",
        }}>
          ⌘
        </div>
        <div style={{
          marginTop: 20,
          fontFamily: "Ubuntu", fontWeight: 500, fontSize: 28,
          color: palette.text, letterSpacing: "0.04em",
        }}>BYOK</div>
        <div style={{
          marginTop: 6,
          fontFamily: "Ubuntu", fontWeight: 400, fontSize: 14,
          color: palette.textPlaceholderAlt, letterSpacing: "0.06em",
        }}>BRING YOUR OWN KEY</div>
      </div>
      {/* loading dots */}
      <div style={{
        position: "absolute", left: 0, right: 0, bottom: 80,
        display: "flex", justifyContent: "center", gap: 8,
      }}>
        {[0,1,2].map(i => (
          <div key={i} style={{
            width: 8, height: 8, borderRadius: 8, background: palette.textPlaceholderAlt,
            opacity: 0.3 + 0.3 * ((i + 1) % 3),
          }} />
        ))}
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// ────────── shared chrome ──────────

function Frame({ children, bg = palette.bg }) {
  return (
    <div style={{
      position: "relative", width: BYOK_W, height: BYOK_H,
      overflow: "hidden", background: bg,
      fontFamily: "Ubuntu, system-ui, sans-serif",
    }}>
      {children}
    </div>
  );
}

function TopBar() {
  return (
    <>
      <div style={{ position: "absolute", left: 29, top: 74 }}>
        <Icon name="menu" />
      </div>
      <span style={{
        position: "absolute", left: 0, right: 0, top: 78,
        textAlign: "center",
        fontWeight: 500, fontSize: 20, color: palette.text,
        letterSpacing: "0.02em",
      }}>BYOK</span>
      <div style={{ position: "absolute", left: 296, top: 74 }}>
        <Icon name="chatDashed" />
      </div>
      <div style={{ position: "absolute", left: 346, top: 74 }}>
        <Icon name="settings" />
      </div>
    </>
  );
}

// Bottom composer dock. Floating sheet w/ subtle top shadow.
function Composer({ value, placeholderColor, top = 705, bgCircle = palette.surfaceTint, sendColor = "#999999" }) {
  return (
    <div style={{
      position: "absolute", left: 0, top, width: BYOK_W, height: 169,
      borderRadius: "20px 20px 0 0", background: palette.surface,
      boxShadow: "0 -5px 20px rgba(0,0,0,0.08)",
    }}>
      <div style={{
        position: "absolute", left: 20, top: 22, right: 20, height: 40,
        fontSize: 20, color: value ? palette.textMuted : placeholderColor || "#949494",
        whiteSpace: "nowrap", overflow: "hidden",
      }}>
        {value || "Ask BYOK"}
        {value && <span style={{
          display: "inline-block", width: 2, height: 22, marginLeft: 1, verticalAlign: "-4px",
          background: palette.text, animation: "byok-blink 1s steps(2) infinite",
        }} />}
      </div>

      <div style={{ position: "absolute", left: 20, top: 75 }}>
        <Icon name="attach" color={palette.textMuted} />
      </div>
      <div style={{
        position: "absolute", left: 61, top: 79,
        display: "flex", alignItems: "center", gap: 4,
      }}>
        <span style={{ fontSize: 15, color: palette.text }}>Qwen Code Fl...</span>
        <Icon name="chevronDown" size={22} color={palette.textMuted} />
      </div>

      <div style={{
        position: "absolute", left: 338, top: 70,
        width: 40, height: 40, borderRadius: 40,
        background: bgCircle,
        display: "flex", alignItems: "center", justifyContent: "center",
      }}>
        <Icon name="send" size={22} color={sendColor} />
      </div>
    </div>
  );
}

function EmptyHero() {
  // Improvement: empty state has a friendly hint instead of a blank canvas
  return (
    <div style={{
      position: "absolute", left: 0, right: 0, top: 290,
      display: "flex", flexDirection: "column", alignItems: "center", gap: 10,
    }}>
      <div style={{
        width: 84, height: 84, borderRadius: 22,
        background: `linear-gradient(135deg, ${palette.accent} 0%, #00B6FF 100%)`,
        display: "flex", alignItems: "center", justifyContent: "center",
        boxShadow: "0 12px 24px rgba(0,151,221,0.18)",
        fontFamily: "Ubuntu", fontWeight: 500, fontSize: 36, color: "#fff",
      }}>⌘</div>
      <div style={{ fontWeight: 500, fontSize: 22, color: palette.text }}>How can I help?</div>
      <div style={{ fontSize: 14, color: palette.textPlaceholderAlt }}>Bring your own key. Pick a model. Chat.</div>
      <div style={{
        marginTop: 28, display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10,
        width: 320,
      }}>
        {["Explain my code", "Summarise an article", "Plan my week", "Translate a phrase"].map((t, i) => (
          <div key={i} style={{
            background: palette.surface, borderRadius: 14, padding: "12px 14px",
            fontSize: 13, color: palette.textMuted, lineHeight: 1.3,
            boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
          }}>{t}</div>
        ))}
      </div>
    </div>
  );
}

function Home1() {
  return (
    <Frame>
      <StatusBar />
      <TopBar />
      <EmptyHero />
      <Composer />
      <HomeIndicator />
    </Frame>
  );
}

// Home_2: same but composer pushed up (keyboard up) with typed text "Hi, How are you?|"
function Home2() {
  return (
    <Frame>
      <StatusBar />
      <TopBar />
      <EmptyHero />
      <Composer value="Hi, How are you?" top={437} bgCircle={palette.bg} sendColor="#555555" />
      <Keyboard top={606} />
    </Frame>
  );
}

// Home_3 in source is identical to Home_1 — render a "first reply" state for variation
function Home3() {
  return (
    <Frame>
      <StatusBar />
      <TopBar />
      {/* user bubble */}
      <div style={{
        position: "absolute", right: 20, top: 290, maxWidth: 280,
        background: palette.accent, color: "#fff",
        padding: "12px 16px", borderRadius: "20px 20px 4px 20px",
        fontSize: 16, lineHeight: 1.35,
      }}>Hi, How are you?</div>
      {/* assistant bubble */}
      <div style={{
        position: "absolute", left: 20, top: 360, maxWidth: 320,
        background: palette.surface, color: palette.text,
        padding: "14px 18px", borderRadius: "20px 20px 20px 4px",
        fontSize: 16, lineHeight: 1.4,
        boxShadow: "0 1px 2px rgba(0,0,0,0.04)",
      }}>
        Doing great, thanks! What can I help you build today?
      </div>
      <div style={{
        position: "absolute", left: 20, top: 470,
        display: "flex", alignItems: "center", gap: 6,
        fontSize: 13, color: palette.textPlaceholderAlt,
      }}>
        <span style={{ width: 6, height: 6, borderRadius: 6, background: palette.accent, animation: "byok-pulse 1.4s ease-in-out infinite" }} />
        Qwen Code Flash · just now
      </div>
      <Composer />
      <HomeIndicator />
    </Frame>
  );
}

// ────────── Sidebars ──────────

function SearchRow() {
  return (
    <div style={{
      position: "absolute", left: 21, top: 90,
      width: 360, height: 60,
      display: "flex", alignItems: "center", gap: 12, padding: "0 21px",
      borderRadius: 18, background: "transparent",
    }}>
      <Icon name="search" size={26} color={palette.textPlaceholderAlt} />
      <span style={{ fontWeight: 500, fontSize: 22, color: palette.textPlaceholderAlt }}>
        Search for chats
      </span>
    </div>
  );
}

function NewChatPill() {
  return (
    <div style={{
      position: "absolute", left: 21, top: 172,
      width: 196, height: 54, borderRadius: 50,
      background: palette.accent,
      boxShadow: "0 4px 14px rgba(0,151,221,0.35)",
      display: "flex", alignItems: "center", paddingLeft: 24, gap: 10,
    }}>
      <Icon name="plus" size={26} color="#fff" />
      <span style={{ fontFamily: "Ubuntu", fontWeight: 500, fontSize: 20, color: "#fff" }}>New Chat</span>
    </div>
  );
}

function NavRow({ icon, label, top }) {
  return (
    <div style={{ position: "absolute", left: 0, right: 0, top, height: 30, display: "flex", alignItems: "center" }}>
      <div style={{ position: "absolute", left: 51 }}><Icon name={icon} /></div>
      <span style={{ position: "absolute", left: 92, fontWeight: 500, fontSize: 20, color: palette.text }}>{label}</span>
      <div style={{ position: "absolute", left: 321 }}><Icon name="chevronRight" size={32} color={palette.text} /></div>
    </div>
  );
}

const CHATS = [
  "Difference in Ubuntu and ...",
  "Android Studio Setup Gui...",
  "Linux Python Alias and Al...",
  "Cinematic Music for Sci-Fi",
  "Why Vehicle Insurance is ...",
  "Declining Job Offer for D...",
  "UPPSC Computer Assistant",
  "Startup Funding and Defe...",
  "Notification Card Example",
  "Package Name Mismatch",
];

function ChatList({ pinnedCount = 0, highlightIndex = -1 }) {
  return (
    <div style={{
      position: "absolute", left: 35, top: 310, width: 331, height: 534,
      borderRadius: 20, background: palette.bg,
      padding: 6, display: "flex", flexDirection: "column", gap: 5,
    }}>
      {CHATS.map((c, i) => {
        const pinned = i < pinnedCount;
        const highlighted = i === highlightIndex;
        return (
          <div key={i} style={{
            position: "relative",
            height: 45, padding: "0 16px",
            display: "flex", alignItems: "center", justifyContent: "space-between",
            borderRadius: i === 0 ? "16px 16px 6px 6px" : i === CHATS.length - 1 ? "6px 6px 16px 16px" : 6,
            background: highlighted ? "#FFFFFF" : palette.surface,
            boxShadow: highlighted ? "0 4px 12px rgba(0,0,0,0.08)" : "none",
          }}>
            <span style={{ fontSize: 18, color: palette.textMuted }}>{c}</span>
            {pinned && <Icon name="pin" size={20} color={palette.text} />}
          </div>
        );
      })}
    </div>
  );
}

function Sidebar1() {
  return (
    <Frame>
      <StatusBar />
      <SearchRow />
      <NewChatPill />
      <NavRow icon="settings" label="Settings" top={258} />
      <NavRow icon="chat" label="Chats" top={326} />
      <HomeIndicator />
    </Frame>
  );
}

function Sidebar2() {
  return (
    <Frame>
      <StatusBar />
      <SearchRow />
      <NewChatPill />
      <NavRow icon="settings" label="Settings" top={258} />
      <NavRow icon="chat" label="Chats" top={326} />
      <ChatList pinnedCount={3} />
      <HomeIndicator />
    </Frame>
  );
}

function Sidebar3() {
  // Long-press context menu over a chat — pin/rename/delete sheet.
  return (
    <Frame>
      <StatusBar />
      <SearchRow />
      <NewChatPill />
      <NavRow icon="settings" label="Settings" top={258} />
      <NavRow icon="chat" label="Chats" top={326} />
      <ChatList pinnedCount={3} highlightIndex={1} />

      {/* dim overlay */}
      <div style={{ position: "absolute", inset: 0, background: "rgba(0,0,0,0.5)" }} />
      {/* highlighted floating chat */}
      <div style={{
        position: "absolute", left: 41, top: 365.5, width: 319, height: 45,
        borderRadius: 14, background: "#fff",
        boxShadow: "0 8px 24px rgba(0,0,0,0.25)",
        display: "flex", alignItems: "center", justifyContent: "space-between",
        padding: "0 16px",
      }}>
        <span style={{ fontSize: 18, color: palette.textMuted }}>Android Studio Setup Gui...</span>
        <Icon name="pin" size={20} color={palette.text} />
      </div>

      {/* bottom action sheet */}
      <div style={{
        position: "absolute", left: 0, right: 0, bottom: 0, height: 229,
        borderRadius: "20px 20px 0 0", background: "#D9D9D9",
      }}>
        <div style={{
          width: 60, height: 5, borderRadius: 5, background: "#555",
          margin: "12px auto 0",
        }} />
        <div style={{ marginTop: 22, display: "flex", flexDirection: "column" }}>
          {[
            { icon: "pin", label: "Pin" },
            { icon: "edit", label: "Rename" },
            { icon: "trash", label: "Delete", danger: true },
          ].map((it, i) => (
            <div key={i} style={{
              display: "flex", alignItems: "center", gap: 18,
              padding: "14px 28px", fontSize: 20, fontWeight: 500,
              color: it.danger ? "#D24545" : palette.text,
            }}>
              <Icon name={it.icon} size={26} color={it.danger ? "#D24545" : palette.text} />
              {it.label}
            </div>
          ))}
        </div>
      </div>
      <HomeIndicator />
    </Frame>
  );
}

// ────────── Keyboard ──────────

function Keyboard({ top = 555 }) {
  // Simplified iOS keyboard reproduction (the .fig referenced an external instance).
  const rows = [
    ["q","w","e","r","t","y","u","i","o","p"],
    ["a","s","d","f","g","h","j","k","l"],
    ["⇧","z","x","c","v","b","n","m","⌫"],
    ["123","🌐","space","return"],
  ];
  return (
    <div style={{
      position: "absolute", left: 0, top, width: BYOK_W, height: 319,
      background: "#D1D5DB", paddingTop: 10,
      fontFamily: "Ubuntu, system-ui, sans-serif",
    }}>
      {rows.map((row, ri) => (
        <div key={ri} style={{
          display: "flex", justifyContent: "center", gap: 6, marginBottom: 11,
          padding: "0 4px",
        }}>
          {row.map((k, ki) => {
            const wide = k === "space" ? 170 : (k === "⇧" || k === "⌫" || k === "123" || k === "return") ? 44 : 32;
            const dark = k === "⇧" || k === "⌫" || k === "123" || k === "🌐" || k === "return";
            return (
              <div key={ki} style={{
                width: wide, height: 42, borderRadius: 5,
                background: dark ? "#ABB0BC" : "#FFFFFF",
                color: "#000", fontSize: k.length > 1 ? 14 : 22,
                display: "flex", alignItems: "center", justifyContent: "center",
                boxShadow: "0 1px 0 rgba(0,0,0,0.35)",
              }}>{k}</div>
            );
          })}
        </div>
      ))}
      <HomeIndicator />
    </div>
  );
}

function KeyboardScreen() {
  return (
    <Frame bg="#D1D5DB">
      <Keyboard top={0} />
    </Frame>
  );
}

// ────────── Canvas ──────────

function App() {
  const S = window.__BYOK_SETTINGS_SCREENS__ || {};
  const X = window.__BYOK_EXTRA_SCREENS__ || {};
  const X2 = window.__BYOK_EXTRA2_SCREENS__ || {};
  const AB = (id, label, children, h = BYOK_H) => (
    <DCArtboard id={id} label={label} width={BYOK_W} height={h}>{children}</DCArtboard>
  );
  return (
    <DesignCanvas title="BYOK · Mobile screens" subtitle="Full app · 24 screens, organized by user journey">
      {/* 1. First launch */}
      <DCSection id="onboarding" title="1 · First launch">
        {AB("splash", "Splash", <Splash />)}
        {AB("onb-welcome", "Welcome", X.Onboarding && <X.Onboarding />)}
        {AB("onb-firstkey", "Pick provider", X.FirstKey && <X.FirstKey />)}
      </DCSection>

      {/* 2. Home & empty states */}
      <DCSection id="home" title="2 · Home">
        {AB("home1", "Empty home", <Home1 />)}
        {AB("chat-nokey", "No key for model", X.NoKey && <X.NoKey />)}
      </DCSection>

      {/* 3. Conversation flow */}
      <DCSection id="conversation" title="3 · Conversation">
        {AB("home2", "Typing", <Home2 />)}
        {AB("home3", "First reply", <Home3 />)}
        {AB("chat-active", "Long conversation", X.ActiveChat && <X.ActiveChat />)}
        {AB("chat-rate", "Rate limit", X2.RateLimit && <X2.RateLimit />)}
      </DCSection>

      {/* 4. Composer surfaces */}
      <DCSection id="composer-surfaces" title="4 · Composer surfaces">
        {AB("chat-model", "Model picker", X.ModelPicker && <X.ModelPicker />)}
        {AB("chat-attach", "Attach sheet", X.AttachSheet && <X.AttachSheet />)}
        {AB("kbd", "Keyboard", <KeyboardScreen />, 319)}
      </DCSection>

      {/* 5. Drawer & history */}
      <DCSection id="drawer" title="5 · Drawer & history">
        {AB("sb1", "Drawer — base", <Sidebar1 />)}
        {AB("sb2", "Drawer — chats", <Sidebar2 />)}
        {AB("sb-search", "Drawer — search", X2.SidebarSearch && <X2.SidebarSearch />)}
        {AB("sb3", "Long press menu", <Sidebar3 />)}
        {AB("sb-delete", "Confirm delete", X2.DeleteConfirm && <X2.DeleteConfirm />)}
      </DCSection>

      {/* 6. Settings */}
      <DCSection id="settings" title="6 · Settings">
        {AB("set-index", "Settings index", S.SettingsIndex && <S.SettingsIndex />)}
        {AB("set-keys", "API Keys", S.APIKeys && <S.APIKeys />)}
        {AB("set-add", "Add a key", S.AddKey && <S.AddKey />)}
        {AB("set-models", "Models", S.Models && <S.Models />)}
        {AB("set-system", "System prompt", X2.SystemPrompt && <X2.SystemPrompt />)}
        {AB("set-appearance", "Appearance", S.Appearance && <S.Appearance />)}
        {AB("set-about", "About", S.About && <S.About />)}
      </DCSection>
    </DesignCanvas>
  );
}

ReactDOM.createRoot(document.getElementById("root")).render(<App />);
