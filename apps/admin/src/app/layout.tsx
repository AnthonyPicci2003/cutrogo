import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "CutroGo Admin",
  description: "Pannello di amministrazione CutroGo",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="it">
      <body>{children}</body>
    </html>
  );
}
