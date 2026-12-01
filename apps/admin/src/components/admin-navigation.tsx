"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

const navigation = [
  { href: "/dashboard", label: "Panoramica", icon: "M3 3h7v7H3z M14 3h7v5h-7z M14 12h7v9h-7z M3 14h7v7H3z" },
  { href: "/requests", label: "Richieste titolari", icon: "M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M10 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8 M20 8v6 M23 11h-6" },
  { href: "/account-requests", label: "Richieste account", icon: "M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M10 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8 M19 8v6 M22 11h-6" },
  { href: "/businesses", label: "Attività", icon: "M3 21h18 M5 21V7l8-4v18 M19 21V11l-6-4 M9 9v.01 M9 12v.01 M9 15v.01 M9 18v.01" },
  { href: "/business-categories", label: "Categorie attività", icon: "M20.6 13.4 11 3.8H4v7l9.6 9.6a2 2 0 0 0 2.8 0l4.2-4.2a2 2 0 0 0 0-2.8z M7.5 7.5h.01" },
  { href: "/events", label: "Eventi", icon: "M8 2v4 M16 2v4 M3 10h18 M5 4h14a2 2 0 0 1 2 2v14H3V6a2 2 0 0 1 2-2z M8 14h.01 M12 14h.01 M16 14h.01 M8 18h.01 M12 18h.01" },
  { href: "/event-categories", label: "Categorie eventi", icon: "M4 5h16 M4 12h16 M4 19h16 M8 5h.01 M8 12h.01 M8 19h.01" },
  { href: "/places", label: "Luoghi", icon: "M20 10c0 5-8 12-8 12S4 15 4 10a8 8 0 1 1 16 0z M12 10a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5z" },
  { href: "/services", label: "Servizi utili", icon: "M12 22s8-4 8-11V5l-8-3-8 3v6c0 7 8 11 8 11z M9 12l2 2 4-4" },
  { href: "/users", label: "Utenti e ruoli", icon: "M16 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2 M10 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8 M20 8v6 M23 11h-6" },
];

export function AdminNavigation() {
  const pathname = usePathname();

  return <NavigationItems pathname={pathname} />;
}

export function AdminNavigationFallback() {
  return <NavigationItems />;
}

function NavigationItems({ pathname }: { pathname?: string }) {
  return (
    <nav className="side-nav" aria-label="Navigazione amministrazione">
      {navigation.map((item) => {
        const active =
          pathname === item.href || pathname?.startsWith(`${item.href}/`);

        return (
          <Link
            aria-current={active ? "page" : undefined}
            href={item.href}
            key={item.href}
          >
            <svg aria-hidden="true" viewBox="0 0 24 24">
              <path d={item.icon} />
            </svg>
            <span>{item.label}</span>
          </Link>
        );
      })}
    </nav>
  );
}
