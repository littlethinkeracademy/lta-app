// LTA logo mark and decorative shapes, from the approved Command Centre mockup.
export function LogoMark({ className = "h-11 w-11" }: { className?: string }) {
  return (
    <svg role="img" aria-label="LTA" viewBox="0 0 40 40" className={`${className} flex-none`}>
      <circle cx="20" cy="20" r="19" fill="#FFFFFF" />
      <g fill="#F3D308">
        <polygon points="13,9 14.6,12.6 18.4,12.8 15.4,15.2 16.5,19 13,16.8 9.5,19 10.6,15.2 7.6,12.8 11.4,12.6" />
        <polygon points="22,6 23,8.4 25.5,8.5 23.6,10 24.3,12.5 22,11 19.7,12.5 20.4,10 18.5,8.5 21,8.4" />
        <polygon points="29,11 29.8,12.8 31.8,13 30.3,14.2 30.8,16.2 29,15.1 27.2,16.2 27.7,14.2 26.2,13 28.2,12.8" />
      </g>
      <path d="M10 31 q4 -8 8 0 M22 31 q4 -9 8 0" stroke="#2B3E9C" strokeWidth="2.4" fill="none" strokeLinecap="round" />
      <circle cx="14" cy="24" r="2.6" fill="#2B3E9C" />
      <circle cx="26" cy="23" r="2.6" fill="#2B3E9C" />
    </svg>
  );
}

export function Swooshes() {
  return (
    <svg aria-hidden="true" viewBox="0 0 260 140" className="pointer-events-none absolute end-0 top-0 h-[140px] w-[260px] rtl:-scale-x-100">
      <g stroke="#64C895" strokeWidth="22" strokeLinecap="round" fill="none">
        <path d="M150 -10 Q130 22 104 40" /><path d="M186 -10 Q162 36 130 64" />
        <path d="M222 -10 Q194 48 158 90" /><path d="M258 -8 Q228 58 190 110" />
        <path d="M280 30 Q256 84 222 126" />
      </g>
    </svg>
  );
}

export function Shapes() {
  return (
    <svg aria-hidden="true" viewBox="0 0 260 110" className="pointer-events-none absolute -bottom-3.5 start-0 h-[110px] w-[260px]">
      <circle cx="46" cy="80" r="44" fill="#5ECBF5" />
      <rect x="88" y="44" width="72" height="72" rx="8" fill="#6ECC9E" transform="rotate(8 124 80)" />
      <polygon points="196,30 206,56 234,57 212,74 220,102 196,86 172,102 180,74 158,57 186,56"
        fill="#F3E10B" stroke="#F3E10B" strokeWidth="6" strokeLinejoin="round" />
      <path d="M246 108 L222 86 A13 13 0 0 1 246 66 A13 13 0 0 1 270 86 Z" fill="#F15B1F" />
    </svg>
  );
}
