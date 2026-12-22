/** Fictional files for the demo: a short speech, and a murmur for a voice. */

const paragraphs = [
  'Mesdames et Messieurs,',
  "C'est un honneur d'ouvrir avec vous cette nouvelle édition du Festival des villes anciennes. Chinguetti, Ouadane, Tichitt et Oualata ne sont pas seulement des lieux de mémoire : ce sont des villes vivantes, où des familles gardent, génération après génération, un savoir unique.",
  "Cette année, trois chantiers nous rassemblent. Le premier est la numérisation des manuscrits. Le deuxième est la formation des jeunes aux métiers du patrimoine. Le troisième est l'accueil de ceux qui viennent découvrir nos villes.",
  "Je remercie les autorités locales, les familles, les artistes et nos partenaires. Ce festival est d'abord le leur.",
  'Je déclare ouvert le Festival des villes anciennes.',
];

/** Latin-1: one character, one byte, so the offsets below are exact. */
const bytes = (s: string) => Uint8Array.from(s, (c) => c.charCodeAt(0) & 255);

const wrap = (text: string, width: number) => {
  const lines = [''];
  for (const word of text.split(' ')) {
    const last = lines.length - 1;
    if ((lines[last] + word).length > width) lines.push(word);
    else lines[last] += (lines[last] && ' ') + word;
  }
  return lines;
};

/** One A4 page, written by hand: no library for a demo. */
export function demoSpeech(): Uint8Array {
  const safe = (s: string) => s.replace(/[\\()]/g, '\\$&');
  const body = paragraphs.flatMap((p) => [...wrap(p, 66), '']);
  const page = [
    'BT /F2 18 Tf 64 760 Td (Ouverture du Festival des villes anciennes) Tj',
    '/F1 13 Tf 21 TL 0 -44 Td',
    ...body.map((l) => `(${safe(l)}) Tj T*`),
    'ET',
  ].join('\n');
  const font = (name: string) => `<< /Type /Font /Subtype /Type1 /BaseFont /${name} /Encoding /WinAnsiEncoding >>`;
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>',
    font('Helvetica'),
    font('Helvetica-Bold'),
    `<< /Length ${page.length} >>\nstream\n${page}\nendstream`,
  ];
  let out = '%PDF-1.4\n';
  const at = objects.map((o, i) => {
    const start = out.length;
    out += `${i + 1} 0 obj\n${o}\nendobj\n`;
    return start;
  });
  const table = out.length;
  out += `xref\n0 ${at.length + 1}\n0000000000 65535 f \n`;
  out += at.map((n) => `${String(n).padStart(10, '0')} 00000 n \n`).join('');
  out += `trailer\n<< /Size ${at.length + 1} /Root 1 0 R >>\nstartxref\n${table}\n%%EOF\n`;
  return bytes(out);
}

/** 6 seconds, WAV, mono, 8 kHz. */
export function demoVoice(): Uint8Array {
  const rate = 8000;
  const length = rate * 6;
  const out = new Uint8Array(44 + length);
  const view = new DataView(out.buffer);
  const text = (at: number, s: string) => out.set(bytes(s), at);
  text(0, 'RIFF');
  view.setUint32(4, 36 + length, true);
  text(8, 'WAVEfmt ');
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true);
  view.setUint16(22, 1, true);
  view.setUint32(24, rate, true);
  view.setUint32(28, rate, true);
  view.setUint16(32, 1, true);
  view.setUint16(34, 8, true);
  text(36, 'data');
  view.setUint32(40, length, true);
  for (let i = 0; i < length; i++) {
    const t = i / rate;
    const syllable = Math.sin(Math.PI * 2.4 * t) ** 2 * (0.6 + 0.4 * Math.sin(1.7 * t));
    out[44 + i] = 128 + Math.round(46 * syllable * Math.sin(2 * Math.PI * (140 + 18 * Math.sin(2.1 * t)) * t));
  }
  return out;
}
