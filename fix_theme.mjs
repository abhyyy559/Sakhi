import fs from 'node:fs';
const p = 'app/lib/core/theme/sakhi_redesign.dart';
let c = fs.readFileSync(p,'utf8');
c = c.replace("import 'package:sakhi/core/theme/phase_colors.dart';", "import 'package:sakhi/core/theme/phase_colors.dart';\nimport 'package:sakhi/core/theme/theme_aware.dart';");
// SakhiDatePill
c = c.replace("      color: Colors.white,\n      borderRadius: BorderRadius.circular(999),\n      border: Border.all(color: Redesign.hairline),", "      color: cardOf(context),\n      borderRadius: BorderRadius.circular(999),\n      border: Border.all(color: lineOf(context)),");
c = c.replace("      style: const TextStyle(\n        fontSize: 14,\n        fontWeight: FontWeight.w600,\n        color: Redesign.ink,\n      ),", "      style: TextStyle(\n        fontSize: 14,\n        fontWeight: FontWeight.w600,\n        color: inkOf(context),\n      ),");
// SakhiUpcomingRow
c = c.replace("    decoration: border\n        ? const BoxDecoration(\n            border: Border(bottom: BorderSide(color: Redesign.hairline)),\n          )\n        : null,", "    decoration: border\n        ? BoxDecoration(\n            border: Border(bottom: BorderSide(color: lineOf(context))),\n          )\n        : null,");
c = c.replace("            style: const TextStyle(fontSize: 16, color: Redesign.ink),", "            style: TextStyle(fontSize: 16, color: inkOf(context)),");
c = c.replace("          style: const TextStyle(\n            fontSize: 15,\n            fontWeight: FontWeight.w700,\n            color: Redesign.ink,\n          ),", "          style: TextStyle(\n            fontSize: 15,\n            fontWeight: FontWeight.w700,\n            color: inkOf(context),\n          ),");
fs.writeFileSync(p,c);
console.log('patched');
