import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "Global Modern Art Gallery | Collect Original Art", description: "Discover original paintings, contemporary art and exceptional works by independent artists from around the world." };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="en"><body>{children}</body></html>; }
