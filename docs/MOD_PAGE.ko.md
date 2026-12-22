# Storm Chaser: mod page text (Korean, ko)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**아이디어 및 버그 제보:** https://github.com/ANobody-59/Storm-Chaser/issues (여기 댓글도 확인합니다)

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **(이 모드는 100% 바이브 코딩으로 만들어졌습니다.)** 코드 한 줄 한 줄, 이 모드를 위해 만든 에셋 하나하나 모두 AI(Claude와 그 서브에이전트)가 작성했으며, 디렉팅과 플레이테스트는 A Nobody가 맡았습니다.

레오니다 곳곳에서 허리케인과 실험적인 토네이도를 쫓고, 휴대폰으로 촬영하고, 지금 보고 있는 장면에 반응하는 라이브 채팅으로 방송하고, 영상을 팔아 진짜 게임 내 현금을 벌어 보세요.

**기능**
- 열대 폭풍부터 카테고리 5까지의 폭풍, 각각 5개 구역과 그에 맞는 날씨
- EF2·EF4 토네이도 [EXPERIMENTAL] (실험적)
- Snapmatic 스타일 LIVE 오버레이, 시청자, 후원, 폭풍 채팅이 있는 휴대폰 촬영
- 영상 라이브러리, 영상은 진짜 게임 내 현금으로 판매
- Chaser HQ 패널(F6): 방송 시작, 영상 판매, 추격 차량 구매, 설정
- VISE Menu의 Storm Chaser 페이지(F4 > Extensions & Custom Menus): 폭풍, 방송, 차량, 설정
- 포토 모드 스크린샷용 촬영 포즈(VISE Menu 페이지에서)
- 추격 차량 7종, 근처에서 오는 운전기사가 배달(F8)
- 밴 레이더 스테이션(F7)
- 바람, 돌풍, 넘어짐, 번개, 날아다니는 잔해
- 눈 근처와 예상 경로를 따라 울리는 폭풍 사이렌
- 눈 근처에서 패닉에 빠지는 사람들과 차량
- 선택 사항, 테스트 안 됨: 오버레이에 실제 Twitch 채팅 표시, 채팅 필터와 Twitch 관리 설정 그대로 적용(아직 실제 방송에서는 시험해 보지 않음)

**요구 사항**
- GTA VI 빌드 1.0.2.1
- Luau 스크립팅을 지원하는 VISE 0.9.1
- `vise.ini`에서 `frame_gen_compat = off`로 설정(프레임 생성이 꺼집니다. 오버레이에 필요합니다)

**알려진 제한 사항**
- 프레임 생성은 반드시 꺼야 합니다(`frame_gen_compat = off`). 프레임 생성과 호환되는 UI를 계획 중입니다
- 차량 안에서는 휴대폰 카메라가 작동하지 않습니다(게임에서 막음). 대신 추격 차량의 블랙박스가 촬영합니다
- 토네이도는 실험적 기능입니다. 깔때기 구름이 어둡게 보이고 아직 조금씩 맥동합니다
- Twitch 채팅은 아직 실제 방송으로 테스트하지 않았습니다

**설치:** `scripts` 폴더를 VISE 폴더에 복사하세요. Twitch 채팅을 쓰려면 `plugins` 안의 파일 두 개도 VISE의 `plugins` 폴더에 복사하고 `storm_twitch.ini`에 채널 이름을 입력하세요.

**안전한가요?**
- 이 모드는 일반 텍스트 Luau 스크립트와 이미지, 사운드, 폰트로 구성됩니다.
- 유일한 프로그램 파일은 선택 사항인 Twitch 플러그인이며, GitHub Actions가 공개 소스 코드로 빌드합니다.
- VirusTotal, Twitch 플러그인: VIRUSTOTAL-LINK
- VirusTotal, 전체 다운로드: VIRUSTOTAL-LINK
- 플러그인에 코드 서명이 없어서 일부 백신 프로그램이 경고를 띄울 수 있습니다. 선택 사항이니 원하지 않으면 건너뛰세요.

**소스 코드 및 문서:** https://github.com/ANobody-59/Storm-Chaser

**버그 및 아이디어:** https://github.com/ANobody-59/Storm-Chaser/issues (버그 제보 시 VISE 폴더의 `vise.log`를 첨부해 주세요)

**크레딧:** A Nobody(제작자). 코드: Claude(Anthropic)와 그 서브에이전트. Barlow 폰트: The Barlow Project Authors(SIL Open Font License). VISE 기반.

Storm Chaser는 팬이 만든 모드로, Rockstar Games 및 Take-Two Interactive와 관련이 없으며 이들의 승인을 받지 않았습니다.
