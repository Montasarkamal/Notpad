import type { Metadata } from "next";
import { headers } from "next/headers";
import "./globals.css";

export async function generateMetadata(): Promise<Metadata> {
  const requestHeaders = await headers();
  const host =
    requestHeaders.get("x-forwarded-host") ??
    requestHeaders.get("host") ??
    "localhost:3000";
  const protocol =
    requestHeaders.get("x-forwarded-proto") ??
    (host.includes("localhost") ? "http" : "https");
  const base = new URL(`${protocol}://${host}`);
  const title = "MNDPad Mac — محرر النصوص والأكواد للماك";
  const description =
    "محرر نصوص وأكواد أصلي وسريع لنظام macOS، مع معاينة HTML حيّة ودعم العربية والملفات الكبيرة.";

  return {
    metadataBase: base,
    title,
    description,
    icons: {
      icon: "/mndpad-icon.png",
      shortcut: "/mndpad-icon.png",
      apple: "/mndpad-icon.png",
    },
    openGraph: {
      title,
      description,
      type: "website",
      locale: "ar",
      images: [
        {
          url: new URL("/og.png", base).toString(),
          width: 1729,
          height: 910,
          alt: "MNDPad Mac — محرر أسرع. أفكار أكبر.",
        },
      ],
    },
    twitter: {
      card: "summary_large_image",
      title,
      description,
      images: [new URL("/og.png", base).toString()],
    },
  };
}

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="ar" dir="rtl">
      <body>{children}</body>
    </html>
  );
}
