// Use 127.0.0.1 (not "localhost"): the backend binds IPv4 loopback only, and on
// some systems "localhost" resolves to IPv6 ::1 first, which refuses the connection.
export const API_BASE = "http://127.0.0.1:31415/api";

export const PLATFORM_COLORS: Record<string, string> = {
  reddit: "#FF4500",
  x: "#1DA1F2",
  youtube: "#FF0000",
  discord: "#5865F2",
  tiktok: "#010101",
  instagram: "#E1306C",
  linkedin: "#0A66C2",
  other: "#6B7280",
};

export const PLATFORM_NAMES: Record<string, string> = {
  reddit: "Reddit",
  x: "X / Twitter",
  youtube: "YouTube",
  discord: "Discord",
  tiktok: "TikTok",
  instagram: "Instagram",
  linkedin: "LinkedIn",
  other: "Other",
};
