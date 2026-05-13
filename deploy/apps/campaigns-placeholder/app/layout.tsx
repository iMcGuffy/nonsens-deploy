import type { Metadata } from "next";
import "./styles.css";

export const metadata: Metadata = {
  title: "NONSENS Campaigns",
  description: "Placeholder for campaigns.nonsens.io",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body>{children}</body>
    </html>
  );
}

