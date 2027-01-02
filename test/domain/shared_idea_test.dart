import 'package:crumb_trail/domain/shared_idea.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a link alone fills only the link', () {
    final s = SharedIdea.parse(
      ' https://www.instagram.com/reel/Abc_1-2/?igsh=x%3D%3D \n',
    );
    expect(s.link, 'https://www.instagram.com/reel/Abc_1-2/?igsh=x%3D%3D');
    expect(s.notes, '');
  });

  test('text around the link goes to the notes', () {
    final s = SharedIdea.parse(
      "Check out Sam's video! https://vm.tiktok.com/ZM123/\n\n85 g yoghurt",
    );
    expect(s.link, 'https://vm.tiktok.com/ZM123/');
    expect(s.notes, "Check out Sam's video!\n\n85 g yoghurt");
  });

  test('punctuation after a link is not part of it', () {
    expect(
      SharedIdea.parse('See (https://example.com/a).').link,
      'https://example.com/a',
    );
    expect(
      SharedIdea.parse('https://example.com/Pie_(dish)').link,
      'https://example.com/Pie_(dish)',
    );
  });

  test('only the first link is used; the others stay in the notes', () {
    final s = SharedIdea.parse('https://a.com/1 https://b.com/2');
    expect(s.link, 'https://a.com/1');
    expect(s.notes, 'https://b.com/2');
  });

  test('text without a link is all notes', () {
    final s = SharedIdea.parse('Brownie\n200 g sugar');
    expect(s.link, '');
    expect(s.notes, 'Brownie\n200 g sugar');
  });
}
