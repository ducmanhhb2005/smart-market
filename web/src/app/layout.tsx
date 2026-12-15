import type { Metadata } from "next";
import { Geist, Geist_Mono } from "next/font/google";
import { cn } from "@/lib/utils";
import "./globals.css";
import { Providers } from "./providers";

const geistSans = Geist({
  variable: "--font-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-mono",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: "Quản trị · Đi chợ thông minh",
  description: "Quản trị tài khoản, danh mục, đơn vị đo và nhật ký hoạt động.",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    // Browser extensions can add classes to the document root before hydration.
    <html
      lang="vi"
      className={cn(geistSans.variable, geistMono.variable)}
      suppressHydrationWarning
    >
      <body>
        <Providers>{children}</Providers>
      </body>
    </html>
  );
}
