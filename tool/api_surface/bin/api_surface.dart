// Prints the public API of package:expandable_animation, one declaration per
// line, sorted, so that a diff of two outputs shows exactly what changed.
//
// Usage: dart run bin/api_surface.dart <package root>
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/element/element.dart';

Future<void> main(List<String> args) async {
  final String root =
      Directory(args.isEmpty ? '.' : args.first).resolveSymbolicLinksSync();
  final String library = '$root/lib/expandable_animation.dart';
  final AnalysisContextCollection collection =
      AnalysisContextCollection(includedPaths: <String>[library]);
  final SomeResolvedLibraryResult result = await collection
      .contextFor(library)
      .currentSession
      .getResolvedLibrary(library);
  if (result is! ResolvedLibraryResult) {
    stderr.writeln('Could not resolve $library: $result');
    exit(1);
  }
  final List<String> lines = <String>[];
  for (final Element element
      in result.element.exportNamespace.definedNames2.values) {
    lines.addAll(describe(element));
  }
  lines.sort();
  stdout.writeln(lines.join('\n'));
}

List<String> describe(Element element) {
  final String name = element.displayName;
  final List<String> lines = <String>['$name: ${element.displayString()}'];
  if (element is InterfaceElement) {
    for (final Element member in <Element>[
      ...element.constructors
          .where((ConstructorElement c) => c.isOriginDeclaration),
      ...element.fields.where((FieldElement f) => f.isOriginDeclaration),
      ...element.getters.where((GetterElement g) => g.isOriginDeclaration),
      ...element.setters.where((SetterElement s) => s.isOriginDeclaration),
      ...element.methods,
    ]) {
      if (member.isPublic) {
        lines.add('$name.${member.displayName}: ${signature(member)}');
      }
    }
  }
  return lines;
}

/// The declaration, with modifiers that displayString leaves out. Redirecting
/// factories (such as the mode constructors) also list the default values of
/// the constructor they redirect to, which is where those defaults live.
String signature(Element element) {
  final String text = element.displayString();
  if (element is FieldElement) {
    final String modifier = element.isConst
        ? 'const '
        : element.isFinal
            ? 'final '
            : '';
    return '${element.isStatic ? 'static ' : ''}$modifier$text';
  }
  if (element is! ExecutableElement) {
    return text;
  }
  final String prefix = element.isStatic ? 'static ' : '';
  final ConstructorElement? target =
      element is ConstructorElement ? element.redirectedConstructor : null;
  if (target == null) {
    return '$prefix$text';
  }
  final List<String> defaults = <String>[
    for (final FormalParameterElement p in target.formalParameters)
      if (p.defaultValueCode != null)
        '${p.displayName} = ${p.defaultValueCode}',
  ];
  return defaults.isEmpty
      ? '$prefix$text'
      : '$prefix$text {defaults: ${defaults.join(', ')}}';
}
