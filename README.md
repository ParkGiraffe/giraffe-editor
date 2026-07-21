# giraffe-editor

네이버 블로그 초안을 노션 스타일 블록 에디터로 오프라인에서 작성하고, 한 번의 실행으로 SmartEditor에 본문과 사진을 붙여넣는 macOS 네이티브 앱입니다. smart-giraffe-editor(Electron)를 대체합니다.

/blog 스킬이 만드는 corpus 폴더(`drafts/<슬러그>/script.md + meta.json + images/`)를 그대로 읽고 쓰기 때문에, 스킬이 만든 초안을 열어 다듬을 수도 있고 새 글을 직접 쓸 수도 있습니다.

## 요구사항

- macOS 26, Xcode 26
- XcodeGen (`brew install xcodegen`)
- Python 3: 매크로 실행용

## 빌드

```bash
xcodegen generate
open GiraffeEditor.xcodeproj
```

## 테스트

```bash
xcodebuild -project GiraffeEditor.xcodeproj -scheme GiraffeEditor -destination 'platform=macOS' test
```
