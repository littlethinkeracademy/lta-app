// Rounded white card and KPI tile, as in the Command Centre mockup.
export function Card({ title, children, className = "" }: { title?: string; children: React.ReactNode; className?: string }) {
  return (
    <section className={`rounded-[20px] bg-white px-5 py-[18px] ${className}`}>
      {title && <h2 className="mb-3 font-heading text-xl font-semibold">{title}</h2>}
      {children}
    </section>
  );
}

export function Kpi({ label, value, note, shape, round }: {
  label: string; value: string | number; note?: string; shape: string; round?: boolean;
}) {
  return (
    <div className="relative min-h-28 overflow-hidden rounded-[20px] bg-white px-[18px] py-4">
      <span className={`absolute -end-4 -top-4 h-[60px] w-[60px] ${round ? "rounded-full" : "rounded-[14px]"}`}
        style={{ background: shape }} />
      <div className="text-[13px] font-bold text-muted">{label}</div>
      <div className="mt-1.5 font-heading text-3xl font-semibold">{value}</div>
      {note && <div className="mt-0.5 text-xs font-bold text-muted">{note}</div>}
    </div>
  );
}

export function PageTitle({ children }: { children: React.ReactNode }) {
  return <h1 className="font-heading text-[32px] font-semibold text-navy">{children}</h1>;
}

// Table with the mockup's navy, rounded header row.
export function Table({ head, children, minWidth = 520 }: { head: string[]; children: React.ReactNode; minWidth?: number }) {
  return (
    <div className="overflow-x-auto">
      <table className="w-full border-collapse text-sm" style={{ minWidth }}>
        <thead>
          <tr className="bg-navy text-start text-white">
            {head.map((h, i) => (
              <th key={i} className={`px-3 py-2.5 text-start font-extrabold ${i === 0 ? "rounded-s-xl" : ""} ${i === head.length - 1 ? "rounded-e-xl" : ""}`}>{h}</th>
            ))}
          </tr>
        </thead>
        <tbody>{children}</tbody>
      </table>
    </div>
  );
}

export function Chip({ tone, children }: { tone: "mint" | "sun" | "orange" | "sky" | "grey"; children: React.ReactNode }) {
  const tones = {
    mint: "bg-mint-soft text-mint-ink", sun: "bg-sun-soft text-sun-ink", orange: "bg-orange-soft text-orange-ink",
    sky: "bg-sky-soft text-sky-ink", grey: "bg-line text-muted",
  };
  return <span className={`inline-block whitespace-nowrap rounded-full px-2.5 py-1 text-xs font-extrabold ${tones[tone]}`}>{children}</span>;
}
