# giraffe-editor

네이버 블로그 초안을 노션 스타일 블록 에디터로 오프라인에서 작성하고, paste_to_naver.py 매크로로 SmartEditor에 붙여넣는 macOS 네이티브 앱입니다. smart-giraffe-editor(Electron + TipTap)를 대체합니다. 설계 배경은 `~/.claude/plans/enumerated-strolling-pixel.md`에 있습니다.

## 코드 작성 원칙

1. 코드 자체가 문서이기 때문에 코드 작성시 가독성을 최우선한다.
2. 작성한 코드는 모두 유지보수 부채로 남기 때문에 최소한의 코드로 구현하며, 패키지의 기본값과 동일한 옵션은 명시하지 않는다.
3. 이름이 코드의 의도를 가장 먼저 드러내기 때문에 구현이 아닌 동작과 도메인이 보이도록 다듬는다.
4. 테스트 제목이 구현에 의존하면 구현 변경만으로 테스트가 깨지기 때문에 도메인 언어로 서술한다.
5. 코드 스멜을 방치할수록 부채가 커지기 때문에 발견 즉시 리팩터링을 한다.
6. 코드 작성은 글쓰기와 같기 때문에 문맥에 맞게 줄을 띄워 논리 흐름과 시각적 편안함을 살린다.

## 스택

| 영역 | 선택 |
|---|---|
| 언어 | Swift 6 |
| UI | SwiftUI, macOS 26 (블록 내 서식은 AttributedString TextEditor) |
| 프로젝트 | XcodeGen. project.yml이 원본이고 .xcodeproj는 생성물이다 |
| 테스트 | Swift Testing |
| 외부 패키지 | 없음. 추가하려면 사용자 승인을 먼저 받는다 |

## 아키텍처

문서는 타입이 정해진 블록 리스트입니다. 범용 리치텍스트 엔진을 쓰지 않습니다.

- `Sources/Model`: Block(paragraph, sessionTitle, subTitle, divider, photo), RichText, EditorState. 백스페이스, Enter, 블록 변환 등 모든 키 동작이 EditorState의 순수 함수라 UI 없이 테스트됩니다.
- `Sources/Markdown`: script.md 부분집합의 파서와 시리얼라이저. 마크다운이 진실의 원천이고, 블록과 마크다운 구문이 1:1이라 왕복 변환이 보장됩니다.
- 섹션 제목 위 구분선은 문서에 저장하지 않습니다. 매크로가 모든 `##` 위에 `<hr>`을 자동 삽입하므로 뷰가 장식으로 그려 보여주기만 합니다. 이전 앱에서 backspace 버그를 만들었던 "제목 + atom 구분선" 짝 결합을 없애기 위한 결정입니다.
- 디스크 계약(`drafts/<slug>/script.md` + `meta.json` + `images/`)은 /blog 스킬과 공유하므로 바꾸지 않습니다.

## 작업 완료 조건

```bash
xcodegen generate
xcodebuild -project GiraffeEditor.xcodeproj -scheme GiraffeEditor -destination 'platform=macOS' test
```

## 하드룰

- 이모지 금지, em dash 금지. 코드 주석과 문서 전부에 적용됩니다.
- `.xcodeproj`를 수기 편집하지 않는다. `project.yml`만 수정하고 `xcodegen generate`로 재생성한다.
- 매크로 안전 규칙: 무인 업로드 금지, 발행 버튼 클릭 자동화 금지, 붙여넣기 전 카운트다운 유지.
- 커밋에 Co-Authored-By 트레일러를 넣지 않는다.
