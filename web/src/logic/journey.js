import { list, loadJSON, normalize } from './content.js';
import { distanceKm, regions } from './geo.js';

// The medicine the person waits for, as in the app: sample data, a made-up active ingredient with test dates.

export const stages = [
  { id: 'studies', short: 'Studies', title: 'In Clinical Studies', detail: 'The treatment is still being studied: volunteers try it, under strict rules.', current: 'studies' },
  { id: 'europe', short: 'Europe', title: 'Under Review in Europe', detail: 'European experts are checking the results of the studies.', current: 'ema' },
  { id: 'italy', short: 'Italy', title: 'Under Review in Italy', detail: 'Europe has approved it. Now Italy decides whether the health service pays for it.', current: 'aifa' },
  { id: 'available', short: 'Available', title: 'Available in Italy', detail: "Italy said yes. Now it reaches hospitals: ask your doctor whether it's right for you.", current: 'region' },
];

export const stops = [
  { id: 'studies', short: 'Studies', title: 'Clinical Studies', detail: 'The treatment is tried on people, in three phases and under strict rules.' },
  { id: 'ema', short: 'EMA', title: 'European Review', detail: 'The European Medicines Agency checks the results of the studies.' },
  { id: 'euApproval', short: 'EU', title: 'European Approval', detail: 'The European Commission authorises the medicine. The count of days starts here.' },
  { id: 'aifa', short: 'AIFA', title: 'AIFA Review', detail: 'AIFA decides whether and how the national health service pays for it.' },
  { id: 'gazzetta', short: 'Gazzetta', title: 'Gazzetta Ufficiale', detail: "AIFA's decision is published, and the medicine joins the list of the ones paid for." },
  { id: 'region', short: 'Region', title: 'Your Region', detail: "The Region and its hospitals organise where and how it's given." },
  { id: 'centre', short: 'Centre', title: 'Authorised Centre', detail: 'For some treatments, only certain centres can prescribe them.' },
  { id: 'doctor', short: 'Doctor', title: 'Your Doctor', detail: "You talk to your doctor, who tells you whether it's right for you." },
];

export const stopNamed = (id) => stops.find((stop) => stop.id === id);

export function stopStatus(stop, stage) {
  const current = stops.findIndex((candidate) => candidate.id === stages[stage].current);
  const index = stops.indexOf(stop);
  return index < current ? 'done' : index === current ? 'current' : 'upcoming';
}

/** The sample's facts for a step: days since Europe approved it, once it has. */
export function journeyFacts(content, stage) {
  const sample = content.esempio;
  const approval = new Date(`${sample.okEuropeo}T00:00:00`);
  const today = new Date();
  today.setHours(0, 0, 0, 0);
  const isApproved = stage >= 2;
  const days = isApproved ? Math.max(0, Math.round((today - approval) / 86_400_000)) : null;
  const months = days == null ? 0 : Math.round(days / 30.44);
  const ago = months < 1 ? 'less than a month ago' : months === 1 ? 'a month ago' : `${months} months ago`;
  return {
    medicine: sample.principioAttivo,
    approval,
    isApproved,
    days,
    usualWait: content.riferimento.giorni,
    timeSentence: days == null ? null : `Europe approved it ${ago}. In Italy it usually takes a little over a year.`,
    questions: content.intanto.domande,
    firstStage: sample.passo,
  };
}

// MARK: Authorised treatments and where care is

let treatmentsFile;
export async function treatmentLines(english, illness) {
  if (!english) return ['To count the authorised treatments, FarmacoSicuro needs the illness\'s medical name: ask your doctor for it.'];
  treatmentsFile ??= loadJSON('trattamenti');
  const file = await treatmentsFile;
  const key = ` ${english.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim()} `;
  if (key.length <= 4) return [];
  const found = file.medicinali.filter((row) => typeof row[0] === 'string' && row[0].includes(key));
  if (!found.length) {
    return [`In Europe, no authorised medicine has «${illness}» among its indications. With your doctor you can look at the other routes the law provides: clinical trials, compassionate use and law 648.`];
  }
  const italy = found.filter((row) => row[2] === 1).length;
  const paid = found.filter((row) => row[3] === 1).length;
  return [
    `In Europe, ${found.length} authorised ${found.length === 1 ? 'medicine has' : 'medicines have'} «${illness}» among their indications.`,
    `In Italy, ${italy} ${italy === 1 ? 'is' : 'are'} sold, and the health service pays for ${paid} (class A or H).`,
  ];
}

let wardsFile;
const hospitals = (count) => (count === 1 ? '1 hospital' : `${count} hospitals`);

export async function wardLines(illness, region, rules) {
  wardsFile ??= loadJSON('reparti');
  const { discipline } = await wardsFile;
  const name = normalize(illness);
  const codes = (rules.find((rule) => rule.parole.some((word) => name.includes(word)))?.codici ?? []).slice(0, 3).filter((code) => discipline[code]);
  if (!codes.length) return ['Not sure yet which ward looks after it: ask your doctor.'];
  const lines = [`It's usually looked after by ${list(codes.map((code) => discipline[code].nome))} wards.`];
  for (const code of codes) {
    const specialty = discipline[code];
    const title = specialty.nome.charAt(0).toUpperCase() + specialty.nome.slice(1);
    const total = Object.values(specialty.regioni).reduce((sum, inRegion) => sum + inRegion.ospedali, 0);
    if (!region) {
      lines.push(`${title}: ${hospitals(total)} in Italy.`);
      continue;
    }
    const here = specialty.regioni[region.name];
    if (here?.ospedali > 0) {
      const towns = Object.entries(here.comuni).sort((a, b) => b[1] - a[1]).slice(0, 3).map(([town]) => town);
      lines.push(`${title}: ${hospitals(here.ospedali)} in ${region.name}, in ${list(towns)}. ${hospitals(total)} in Italy.`);
    } else {
      const nearest = regions
        .filter((candidate) => (specialty.regioni[candidate.name]?.ospedali ?? 0) > 0)
        .sort((a, b) => distanceKm(region.latitude, region.longitude, a.latitude, a.longitude) - distanceKm(region.latitude, region.longitude, b.latitude, b.longitude))
        .slice(0, 2)
        .map((candidate) => `${candidate.name} (${specialty.regioni[candidate.name].ospedali})`);
      lines.push(`${title}: none in ${region.name}. The nearest: ${list(nearest)}.`);
    }
  }
  if (!region) lines.push('Add your region to see the nearest ones.');
  return lines;
}
