import { AppWindow, Bank, CheckCircle, DeviceMobile, Globe, Hourglass, MagnifyingGlass, PaperPlaneTilt, SealCheck, ShieldCheck, Warning, WarningCircle, XCircle } from '@phosphor-icons/react';
import { useRef, useState } from 'react';
import { BlockedPage, SafariBar, WarningBanner, pageFor, verdictFor } from './Browser.jsx';
import { careAdvice, site } from '../logic/content.js';
import { Row, Section, Sheet } from './ui.jsx';

// The protection as on the iPhone, after Lorenzo's live blocking. The web can't read the screen: Turn On plays its
// states, and Browse Safely opens the made-up sites in ios/demo.

const states = {
  off: { title: 'Not Protected', detail: 'Turn on protection to check shops and ads in any app before you buy.', tint: 'var(--label2)' },
  on: { title: 'Protected', detail: "Checking shops and ads as you browse. You're warned only if a seller isn't on the Ministry of Health's list.", tint: 'var(--blue)' },
};

/** The threats flagged so far, in an arc that fills as the protection gets ready, like Health's Readiness. */
function Gauge({ threats, progress, tint, isActive }) {
  const size = 260;
  const lineWidth = 30;
  const radius = size / 2 - lineWidth / 2;
  const sweep = 240;
  const start = 90 + (360 - sweep) / 2;
  const point = (fraction) => {
    const angle = ((start + sweep * fraction) * Math.PI) / 180;
    return [size / 2 + radius * Math.cos(angle), size / 2 + radius * Math.sin(angle)];
  };
  const arc = (to) => {
    const [x1, y1] = point(0);
    const [x2, y2] = point(to);
    return `M ${x1} ${y1} A ${radius} ${radius} 0 ${sweep * to > 180 ? 1 : 0} 1 ${x2} ${y2}`;
  };
  const [dotX, dotY] = point(progress);
  return (
    <div style={{ position: 'relative', width: size, height: size, marginBottom: -size * 0.18 }}>
      <svg width={size} height={size} aria-hidden="true">
        <path d={arc(1)} fill="none" stroke="var(--fill3)" strokeWidth={lineWidth} strokeLinecap="round" />
        {progress > 0 && (
          <>
            <path d={arc(progress)} fill="none" stroke={tint} strokeOpacity="0.25" strokeWidth={lineWidth} strokeLinecap="round" style={{ transition: 'all 1.2s' }} />
            {isActive && <circle cx={dotX} cy={dotY} r={lineWidth * 0.8} fill={tint} opacity="0.15" />}
            <circle cx={dotX} cy={dotY} r={lineWidth * 0.4} fill={tint} />
          </>
        )}
      </svg>
      <div style={{ position: 'absolute', inset: 0, display: 'grid', placeContent: 'center', textAlign: 'center' }}>
        <div style={{ font: '600 64px/1 var(--rounded)', color: tint }}>{threats}</div>
        <div className="subheadline secondary">Threats Flagged</div>
      </div>
    </div>
  );
}

function Requirements({ met }) {
  const items = [
    ['Screen Reading', <DeviceMobile size={20} />],
    ['Live Activities', <AppWindow size={20} weight="fill" />],
    ['Screen Time', <Hourglass size={20} />],
  ];
  return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 16 }}>
      {items.map(([title, icon], index) => (
        <div key={title} style={{ display: 'flex', alignItems: 'center', gap: 16 }} aria-label={`${title}: ${met ? 'On' : 'Off'}`}>
          {index > 0 && <span style={{ width: 1, height: 20, background: 'var(--separator)' }} />}
          <span style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
            <span className="secondary">{icon}</span>
            {met ? <CheckCircle size={20} weight="fill" className="tint" /> : <WarningCircle size={20} weight="fill" style={{ color: 'var(--orange)' }} />}
          </span>
        </div>
      ))}
    </div>
  );
}

const articles = [
  {
    title: 'How to Spot an Illegal Online Pharmacy',
    summary: 'Four checks anyone can do before buying medicine online.',
    icon: <MagnifyingGlass size={72} weight="bold" />,
    colors: ['#00c8b3', '#34c759'],
    sections: [
      ['', 'Buying medicine online is easy, but buying it safely takes a closer look. In Italy, 69% of people surveyed have bought a medicine online, yet only 43% of illegal ads are recognized as illegal.'],
      ['Look for the EU Logo', "Every pharmacy allowed to sell online in Italy shows a common EU logo with the Italian flag. Tap it: it should open the Ministry of Health's page with that seller's name. If it opens anything else, or nothing at all, don't buy."],
      ['No Prescription Medicines Online', "In Italy, websites can sell only medicines that don't need a prescription. If a site offers a prescription medicine, it's illegal, however professional it looks."],
      ['Ask a Person', "If something doesn't feel right, ask your pharmacist or doctor. They can tell you where to find what you need, safely. In an emergency, call 112."],
    ],
  },
  {
    title: 'How FarmacoSicuro Reads Your Screen',
    summary: "What it looks at, when, and why nothing leaves your iPhone.",
    icon: <DeviceMobile size={72} weight="bold" />,
    colors: ['#00c0e8', '#0088ff'],
    sections: [
      ['', 'When protection is on, FarmacoSicuro looks at your screen the way you do, so it can spot a medicine offer in any app: a browser, Instagram, TikTok or WhatsApp.'],
      ['What It Looks At', "About every second and a half, FarmacoSicuro reads the words on screen. It doesn't keep the picture: each one is gone as soon as it's read."],
      ['Turning It Off', 'Tap Turn Off Protection, or tap the red indicator at the top of the screen and stop sharing. FarmacoSicuro stops reading right away.'],
    ],
  },
  {
    title: 'Where the Official Lists Come From',
    summary: 'The public data behind every verdict, and how up to date it is.',
    icon: <Bank size={72} weight="bold" />,
    colors: ['#ffcc00', '#ff8d28'],
    sections: [
      ['', "FarmacoSicuro doesn't guess. Every verdict comes from lists published by Italian authorities, and the app carries them with it, so checks work even without a connection."],
      ['Medicines From AIFA', 'AIFA, the Italian Medicines Agency, publishes every authorized medicine pack and whether it needs a prescription. FarmacoSicuro carries 10,513 medicines and 3,184 active ingredients.'],
      ['Sellers From the Ministry of Health', 'The Ministry of Health keeps the list of pharmacies and shops allowed to sell medicines online.'],
    ],
  },
  {
    title: 'How a Verdict Is Decided',
    summary: 'The simple rules that tell a legal seller from an illegal one.',
    icon: <ShieldCheck size={72} weight="bold" />,
    colors: ['#cb30e0', '#ff2d55'],
    sections: [
      ['Does It Need a Prescription?', 'If a page sells a medicine that needs a prescription, the verdict is Illegal Sale in Italy, on any website.'],
      ['Is the Seller on the List?', "If the site, page or account is on the Ministry of Health's list, the verdict is Authorized Seller. Otherwise, it's an Illegal Seller."],
      ['A Person Has the Last Word', "FarmacoSicuro tells you what the official lists say, and it never gives medical advice. If you're not sure, ask your pharmacist or doctor. In an emergency, call 112."],
    ],
  },
];

const time = (date) => date.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' });

export function ProtectionView({ protection }) {
  const [article, setArticle] = useState(null);
  const [threat, setThreat] = useState(null);
  const [isBrowsing, setBrowsing] = useState(false);
  const state = states[protection.isActive ? 'on' : 'off'];
  const today = protection.threats.filter((item) => item.date.toDateString() === new Date().toDateString()).length;
  return (
    <>
      <div className="chips-bar">
        <div className="chips">
          <SummaryChip icon={<Warning size={26} weight="fill" style={{ color: 'var(--orange)' }} />} title="Threats Today" value={today} />
          <SummaryChip icon={<SealCheck size={26} weight="fill" className="tint" />} title="Official Lists" value="AIFA and Ministry" onClick={() => setArticle(articles[2])} />
          <SummaryChip icon={<PaperPlaneTilt size={26} weight="fill" style={{ color: '#5856d6' }} />} title="Sent to AIFA" value={protection.reportsSent} />
          <SummaryChip icon={<Globe size={26} weight="fill" style={{ color: 'var(--green)' }} />} title="Browse Safely" value="Open" onClick={() => setBrowsing(true)} />
        </div>
      </div>
      <div className="protection">
        <div className="list">
          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 20, paddingTop: 8 }}>
            <Gauge threats={protection.flagged} progress={protection.isActive ? 1 : 0} tint={state.tint} isActive={protection.isActive} />
            <Requirements met={protection.isActive} />
          </div>
          <div style={{ padding: '28px 4px 24px' }}>
            <div className="title1">{state.title}</div>
            <div className="secondary" style={{ marginTop: 6 }}>
              {state.detail}
            </div>
          </div>
          <button className="prominent full" onClick={() => protection.setActive(!protection.isActive)}>
            {protection.isActive ? 'Turn Off Protection' : 'Turn On Protection'}
          </button>


          <Section header="Recent Threats">
            {protection.threats.length === 0 ? (
              <Row>
                <ShieldCheck size={24} weight="fill" style={{ color: 'var(--green)' }} /> No threats flagged yet
              </Row>
            ) : (
              protection.threats.slice(0, 3).map((item) => (
                <Row key={item.id} onClick={() => setThreat(item)}>
                  <span style={{ width: 34, height: 34, borderRadius: 9, display: 'grid', placeItems: 'center', background: 'linear-gradient(var(--red), #e0262b)', color: '#fff', flex: 'none' }}>
                    <XCircle size={20} weight="fill" />
                  </span>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div className="headline">{item.shortTitle}</div>
                    <div className="subheadline secondary" style={{ overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                      {item.seller ?? 'Ad on screen'}
                    </div>
                  </div>
                  <span className="subheadline secondary">{time(item.date)}</span>
                </Row>
              ))
            )}
          </Section>

          <Section header="Articles" plain>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              {articles.map((item) => (
                <button key={item.title} onClick={() => setArticle(item)} style={{ borderRadius: 24, overflow: 'hidden', background: 'var(--grouped2)', textAlign: 'left' }}>
                  <div className="article-art" style={{ background: `linear-gradient(135deg, ${item.colors[0]}, ${item.colors[1]})` }}>
                    {item.icon}
                  </div>
                  <div style={{ padding: 16 }}>
                    <div className="title3 bold">{item.title}</div>
                    <div className="secondary">{item.summary}</div>
                  </div>
                </button>
              ))}
            </div>
          </Section>
        </div>
      </div>

      <Sheet open={!!article} onClose={() => setArticle(null)} title={article?.title}>
        {article && (
          <div>
            <div className="article-art" style={{ height: 220, background: `linear-gradient(135deg, ${article.colors[0]}, ${article.colors[1]})` }}>
              {article.icon}
            </div>
            <div style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 20 }}>
              <div className="large-title">{article.title}</div>
              {article.sections.map(([heading, text]) => (
                <div key={heading + text}>
                  {heading && <div className="title2" style={{ marginBottom: 8 }}>{heading}</div>}
                  <div>{text}</div>
                </div>
              ))}
            </div>
          </div>
        )}
      </Sheet>

      {isBrowsing && <Browser protection={protection} onClose={() => setBrowsing(false)} />}

      <Sheet open={!!threat} onClose={() => setThreat(null)} size="medium">
        {threat && (
          <div className="list">
            <div style={{ padding: '0 4px' }}>
              <div className="headline" style={{ color: 'var(--red)', display: 'flex', gap: 6, alignItems: 'center' }}>
                <XCircle size={20} weight="fill" /> Illegal
              </div>
              <div className="large-title">{threat.title}</div>
              <div className="title3 secondary">{threat.detail}</div>
            </div>
            <Section footer={careAdvice}>
              <Row>
                Seller <span className="value">{threat.seller ?? 'Not shown'}</span>
              </Row>
              <Row>
                When <span className="value">{time(threat.date)}</span>
              </Row>
            </Section>
          </div>
        )}
      </Sheet>
    </>
  );
}

function SummaryChip({ icon, title, value, onClick }) {
  return (
    <button className="summary-chip" onClick={onClick} disabled={!onClick} style={{ cursor: onClick ? 'pointer' : 'default' }}>
      {icon}
      <div className="subheadline">
        <div className="secondary">{title}</div>
        <div className="bold">{value}</div>
      </div>
    </button>
  );
}

/** Browse Safely: Lorenzo's browser with FarmacoSicuro built in, on the made-up sites. */
function Browser({ protection, onClose }) {
  const frame = useRef(null);
  const [page, setPage] = useState(pageFor('/demo/index.html'));
  const [warning, setWarning] = useState(null);
  const loaded = () => {
    const next = pageFor(frame.current?.contentWindow?.location.pathname ?? '');
    setPage(next);
    const verdict = verdictFor(next);
    setWarning(verdict?.isIllegal ? verdict : null);
    protection.check(verdict, { inBrowser: true });
  };
  return (
    <div className="browser">
      <div className="browser-page">
        <iframe ref={frame} className="demo-frame" src={site('/demo/index.html')} title="Browse Safely" onLoad={loaded} />
        {page.blocked && <BlockedPage address={page.address} />}
      </div>
      {warning && !page.blocked && <WarningBanner verdict={warning} onClose={() => setWarning(null)} />}
      <SafariBar
        address={page.address}
        onClose={onClose}
        onBack={() => frame.current?.contentWindow?.history.back()}
        onReload={() => frame.current?.contentWindow?.location.reload()}
      />
    </div>
  );
}
