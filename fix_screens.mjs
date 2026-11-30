import fs from 'node:fs';
function patch(p, fn) {
  let c = fs.readFileSync(p,'utf8');
  c = fn(c);
  c = c.replace(/style: const TextStyle\(/g, 'style: TextStyle(');
  c = c.replace(/const Text\(/g, 'Text(');
  c = c.replace(/const Icon\(/g, 'Icon(');
  fs.writeFileSync(p,c);
}
const imp = "import 'package:sakhi/core/theme/theme_aware.dart';\n";
function addImport(c, anchor) {
  if (c.includes('theme_aware.dart')) return c;
  return c.replace(anchor, anchor + '\n' + imp.trimEnd());
}

patch('app/lib/core/lock/widgets/lock_screen.dart', c => {
  c = addImport(c, "import 'package:sakhi/core/theme/sakhi_redesign.dart';");
  c = c.split('backgroundColor: Redesign.paper').join('backgroundColor: paperOf(context)');
  c = c.split('color: Redesign.ink').join('color: inkOf(context)');
  c = c.split('color: Redesign.muted').join('color: mutedOf(context)');
  c = c.split('Border.all(color: Redesign.ink, width: 2)').join('Border.all(color: inkOf(context), width: 2)');
  return c;
});

patch('app/lib/features/partner_mode/presentation/screens/partner_screen.dart', c => {
  c = addImport(c, "import 'package:sakhi/core/theme/sakhi_redesign.dart';");
  c = c.split('backgroundColor: Redesign.paper').join('backgroundColor: paperOf(context)');
  c = c.split('color: Redesign.ink').join('color: inkOf(context)');
  c = c.split('color: Redesign.muted').join('color: mutedOf(context)');
  c = c.split('color: Colors.white,').join('color: cardOf(context),');
  c = c.split('border: Border.all(color: Redesign.hairline').join('border: Border.all(color: lineOf(context)');
  return c;
});

patch('app/lib/features/health_connect/presentation/screens/health_connect_screen.dart', c => {
  c = addImport(c, "import 'package:sakhi/core/theme/sakhi_redesign.dart';");
  c = c.split('backgroundColor: Redesign.paper').join('backgroundColor: paperOf(context)');
  c = c.split('color: Redesign.ink').join('color: inkOf(context)');
  c = c.split('color: Redesign.muted').join('color: mutedOf(context)');
  c = c.split('color: Colors.white,').join('color: cardOf(context),');
  c = c.split('border: Border.all(color: Redesign.hairline').join('border: Border.all(color: lineOf(context)');
  return c;
});
console.log('patched screens');
