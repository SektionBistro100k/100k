import "./globals.css";
export const metadata = { title: "Telegram League" };
export default function Layout({ children }: { children: React.ReactNode }) {
  return <html lang="sv"><body>{children}</body></html>;
}
