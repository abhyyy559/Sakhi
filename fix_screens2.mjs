import fs from 'node:fs';
function patch(p, anchor) {
  let c = fs.readFileSync(p,'utf8');
  if (!c.includes('theme_aware.dart')) c = c.replace(anchor, anchor + "\nimport 'package:sakhi/core/theme/theme_aware.dart';");
  c = c.split('backgroundColor: Redesign.paper').join('backgroundColor: paperNow()');
  c = c.split('color: Redesign.ink').join('color: inkNow()');
  c = c.split('color: Redesign.muted').join('color: mutedNow()');
  c = c.split('color: Colors.white,').join('color: cardNow(),');
  c = c.split('border: Border.all(color: Redesign.hairline').join('border: Border.all(color: lineNow()');
  c = c.split('BorderSide(color: Redesign.hairline').join('BorderSide(color: lineNow()');
  c = c.replace(/style: const TextStyle\(/g,'style: TextStyle(');
  c = c.replace(/const Text\(/g,'Text(');
  c = c.replace(/const Icon\(/g,'Icon(');
  c = c.replace(/const Expanded\(/g,'Expanded(');
  c = c.replace(/const Padding\(/g,'Padding(');
  c = c.replace(/const Column\(/g,'Column(');
  c = c.replace(/const Row\(/g,'Row(');
  c = c.replace(/const Container\(/g,'Container(');
  fs.writeFileSync(p,c);
}
patch('app/lib/features/partner_mode/presentation/screens/partner_screen.dart', "import 'package:sakhi/core/theme/sakhi_redesign.dart';");
patch('app/lib/features/health_connect/presentation/screens/health_connect_screen.dart', "import 'package:sakhi/core/theme/sakhi_redesign.dart';");
console.log('done');
