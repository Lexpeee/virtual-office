"use client";

import { useEffect, useRef } from "react";
import { createOffice } from "pixel-office";

const POLL_MS = 2000;

const savedDesk = () => {
  const value = window.localStorage.getItem("office-desk");
  return value === null ? undefined : Number(value);
};

export function Office({ name }: { name: string }) {
  const box = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!box.current) return;
    const office = createOffice(box.current, {
      user: { name, desk: savedDesk() },
      onDeskChange: (desk) => window.localStorage.setItem("office-desk", String(desk)),
    });

    // Show the real helpers noted by the tracking script.
    let timer: ReturnType<typeof setTimeout>;
    let stopped = false;
    const poll = async () => {
      try {
        const response = await fetch("/api/helpers", { cache: "no-store" });
        if (response.ok && !stopped) office.setCoworkers(await response.json());
      } catch {
        // The server is restarting; try again next time.
      }
      if (!stopped) timer = setTimeout(poll, POLL_MS);
    };
    poll();

    return () => {
      stopped = true;
      clearTimeout(timer);
      office.destroy();
    };
  }, [name]);

  return <div ref={box} style={{ height: "100dvh" }} />;
}
