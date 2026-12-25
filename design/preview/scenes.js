/* Pretend videos for the preview. All drawn here, nothing copied from Instagram or YouTube. */
const SCENES = [
  {
    who: 'Tuesday the cat',
    says: 'He does this every single morning',
    art: `
      <rect width="390" height="844" fill="#66817F"/>
      <rect x="236" y="150" width="112" height="150" rx="6" fill="#587170"/>
      <rect x="248" y="162" width="88" height="126" rx="3" fill="#7F9A97"/>
      <path d="M82 580V470C82 410 116 380 152 380S222 410 222 470V580Z" fill="#2A2E30"/>
      <path d="M84 352L92 268L134 306ZM220 352L212 268L170 306Z" fill="#2A2E30"/>
      <circle cx="152" cy="362" r="72" fill="#2A2E30"/>
      <ellipse cx="126" cy="356" rx="14" ry="17" fill="#C9DAD6"/>
      <ellipse cx="180" cy="356" rx="14" ry="17" fill="#C9DAD6"/>
      <g class="sc-look"><ellipse cx="128" cy="358" rx="5" ry="13" fill="#1A1D1E"/><ellipse cx="182" cy="358" rx="5" ry="13" fill="#1A1D1E"/></g>
      <path d="M145 382H161L153 391Z" fill="#8C6A66"/>
      <g class="sc-glass">
        <path d="M258 494H306L300 566H264Z" fill="#B9CFCC" opacity=".85"/>
        <path d="M260 520H304L300 566H264Z" fill="#86A9A8"/>
      </g>
      <g class="sc-paw"><rect x="160" y="528" width="96" height="36" rx="18" fill="#2A2E30"/><circle cx="240" cy="546" r="19" fill="#3A3F41"/></g>
      <rect y="564" width="390" height="280" fill="#45524F"/>
      <rect y="564" width="390" height="10" fill="#56655F"/>`,
  },
  {
    who: 'Noor cooks',
    says: 'The flip took me 40 tries',
    art: `
      <rect width="390" height="844" fill="#8F5F52"/>
      <rect y="0" width="390" height="250" fill="#99695B"/>
      <g fill="#A97A6B"><rect x="0" y="82" width="390" height="3"/><rect x="0" y="166" width="390" height="3"/><rect x="96" y="0" width="3" height="82"/><rect x="236" y="0" width="3" height="82"/><rect x="40" y="85" width="3" height="81"/><rect x="180" y="85" width="3" height="81"/><rect x="320" y="85" width="3" height="81"/></g>
      <rect y="650" width="390" height="194" fill="#3B3330"/>
      <rect x="60" y="640" width="230" height="16" rx="8" fill="#26211F"/>
      <g class="sc-pan">
        <path d="M262 600L420 560V584L268 622Z" fill="#2B2624"/>
        <ellipse cx="170" cy="604" rx="118" ry="24" fill="#1F1B1A"/>
        <path d="M52 604A118 24 0 0 0 288 604L270 634A104 18 0 0 1 70 634Z" fill="#2B2624"/>
      </g>
      <g class="sc-cake"><g class="sc-cake-turn"><ellipse cx="170" cy="596" rx="84" ry="17" fill="#B98A62"/><ellipse cx="170" cy="589" rx="84" ry="16" fill="#DDBB95"/><ellipse cx="162" cy="588" rx="52" ry="9" fill="#C99F76"/></g></g>`,
  },
  {
    who: 'Ana on wheels',
    says: 'Third week of learning this',
    art: `
      <rect width="390" height="844" fill="#7389A3"/>
      <rect y="430" width="390" height="414" fill="#5E738C"/>
      <g fill="#53677F"><rect x="20" y="330" width="60" height="110"/><rect x="92" y="286" width="46" height="154"/><rect x="250" y="306" width="54" height="134"/><rect x="316" y="350" width="74" height="90"/></g>
      <path d="M0 440H18A178 210 0 0 0 372 440H390V844H0Z" fill="#3D4A5B"/>
      <path d="M18 440A178 210 0 0 0 372 440" fill="none" stroke="#A9B8C8" stroke-width="5"/>
      <g class="sc-skate">
        <rect x="160" y="634" width="70" height="8" rx="4" fill="#20262E"/>
        <circle cx="173" cy="644" r="5" fill="#C8D2DC"/><circle cx="217" cy="644" r="5" fill="#C8D2DC"/>
        <path d="M178 632L188 596L206 612L214 632" fill="none" stroke="#20262E" stroke-width="13" stroke-linecap="round" stroke-linejoin="round"/>
        <path d="M190 598L198 552" stroke="#B4574A" stroke-width="24" stroke-linecap="round"/>
        <path d="M196 560L164 574M198 560L232 546" stroke="#B4574A" stroke-width="10" stroke-linecap="round"/>
        <circle cx="203" cy="522" r="16" fill="#C99A7E"/><path d="M186 521A17 17 0 0 1 220 519Z" fill="#20262E"/>
      </g>`,
  },
  {
    who: 'Rain sounds',
    says: 'Rain on my window, no talking',
    art: `
      <rect width="390" height="844" fill="#2E3947"/>
      <g fill="#253040"><rect x="0" y="330" width="96" height="514"/><rect x="110" y="250" width="110" height="594"/><rect x="236" y="380" width="70" height="464"/><rect x="318" y="290" width="72" height="554"/></g>
      <g fill="#7E93A8"><rect x="18" y="360" width="16" height="22"/><rect x="58" y="402" width="16" height="22"/><rect x="18" y="486" width="16" height="22"/><rect x="130" y="284" width="18" height="26"/><rect x="180" y="334" width="18" height="26"/><rect x="130" y="434" width="18" height="26"/><rect x="180" y="484" width="18" height="26"/><rect x="254" y="412" width="14" height="20"/><rect x="336" y="330" width="16" height="24"/><rect x="362" y="430" width="16" height="24"/></g>
      <g class="sc-bus"><rect x="-150" y="650" width="150" height="62" rx="10" fill="#96534C"/><g fill="#C5D2DE"><rect x="-138" y="662" width="26" height="22" rx="3"/><rect x="-104" y="662" width="26" height="22" rx="3"/><rect x="-70" y="662" width="26" height="22" rx="3"/><rect x="-36" y="662" width="26" height="22" rx="3"/></g><circle cx="-118" cy="714" r="11" fill="#161C24"/><circle cx="-34" cy="714" r="11" fill="#161C24"/></g>
      <rect y="720" width="390" height="124" fill="#1D2632"/>
      <g class="sc-rain" stroke="#A9BDD0" stroke-width="2" stroke-linecap="round" opacity=".55">${rain()}</g>
      <g fill="#1A222C"><rect x="188" y="0" width="14" height="844"/><rect x="0" y="196" width="390" height="14"/></g>`,
  },
  {
    who: 'Sam juggles',
    says: 'Day 212 of a thousand touches',
    art: `
      <rect width="390" height="844" fill="#8FA9A2"/>
      <rect y="470" width="390" height="374" fill="#617D58"/>
      <rect y="470" width="390" height="6" fill="#75916B"/>
      <g fill="none" stroke="#E4EAE2" stroke-width="5" opacity=".6"><path d="M222 470V354H372V470"/><path d="M0 604H390" stroke-width="4"/></g>
      <g stroke-linecap="round" stroke-linejoin="round" fill="none">
        <path d="M128 560L122 648L118 730" stroke="#C39479" stroke-width="22"/>
        <path d="M104 742H136" stroke="#23282B" stroke-width="22"/>
        <path d="M136 420V560" stroke="#39556B" stroke-width="66"/>
        <path d="M112 404L76 470L96 520M160 404L206 450L240 430" stroke="#39556B" stroke-width="20"/>
        <g class="sc-kick"><path d="M146 562L188 616L222 668" stroke="#C39479" stroke-width="22"/><path d="M226 676L252 662" stroke="#23282B" stroke-width="22"/></g>
      </g>
      <circle cx="136" cy="338" r="34" fill="#C39479"/><path d="M100 334A36 36 0 0 1 172 330L160 322Q134 312 104 344Z" fill="#23282B"/>
      <g class="sc-ball"><g class="sc-ball-turn"><circle cx="254" cy="626" r="25" fill="#EDEFEC"/><path d="M254 614L265 622L261 635H247L243 622Z" fill="#23282B"/><path d="M254 601V607M278 620L272 622M269 646L265 641M239 646L243 641M230 620L236 622" stroke="#23282B" stroke-width="5"/></g></g>`,
  },
  {
    who: 'A bowl a day',
    says: 'From lump to bowl in one take',
    art: `
      <rect width="390" height="844" fill="#877B70"/>
      <rect x="0" y="150" width="390" height="12" fill="#6F645A"/>
      <g fill="#6F645A"><path d="M40 150V112Q40 100 52 100H80Q92 100 92 112V150Z"/><path d="M122 150Q110 116 134 96H158Q182 116 170 150Z"/><path d="M212 150V124H266V150Z"/><path d="M306 150Q296 108 322 90H334Q360 108 350 150Z"/></g>
      <rect y="690" width="390" height="154" fill="#4A423B"/>
      <rect x="176" y="622" width="38" height="80" fill="#38322D"/>
      <ellipse cx="195" cy="622" rx="150" ry="28" fill="#38322D"/>
      <ellipse cx="195" cy="612" rx="150" ry="28" fill="#574E46"/>
      <g class="sc-clay">
        <path d="M128 606Q96 520 104 446H286Q294 520 262 606A67 14 0 0 1 128 606Z" fill="#B7774F"/>
        <ellipse cx="195" cy="446" rx="91" ry="20" fill="#8E5836"/>
        <ellipse cx="195" cy="450" rx="78" ry="14" fill="#6E4227"/>
      </g>
      <g class="sc-lines" fill="none" stroke="#C98C64" stroke-width="4" stroke-linecap="round"><path d="M112 492Q150 512 214 510"/><path d="M122 548Q180 572 246 556"/></g>
      <g fill="none" stroke="#C49A80" stroke-width="36" stroke-linecap="round" stroke-linejoin="round" class="sc-hands"><path d="M-10 640L58 560L92 520"/><path d="M400 640L332 560L298 520"/></g>`,
  },
];

function rain() {
  let lines = '';
  for (let i = 0; i < 34; i++) {
    const x = (i * 83) % 390;
    const y = (i * 137) % 844;
    lines += `<path d="M${x} ${y}v${18 + (i % 4) * 6}M${x} ${y - 844}v${18 + (i % 4) * 6}"/>`;
  }
  return lines;
}
