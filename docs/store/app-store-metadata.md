# あさじたくレース: App Store に出す文と申告

- 作った日: 2026-12-28。2026-12-29 に夜間の改善（#14・#18）に合わせて直した。状態: 2026-12-29 19:25 に 1.0 (4) を審査に提出し、「審査待ち」。App Store Connect（ASC）には、この文書のとおり入れて読み戻した
- 元にしたもの: main の 1b1d4ff のコードと `docs/concept.md`。アプリ ID 6852593834、Bundle ID com.asapapalab.AsaJitakuRace
- ページの公開は 2026-12-28 に shinya がカードで OK。ASC への入力と審査への提出も、2026-12-29 に shinya がカードで OK。審査に通った後の公開は、別に OK をもらう
- 形は、さかいめ（es0612/Sakaime の `docs/store/`）にそろえた

## 1. 名前・サブタイトル・カテゴリ

| 項目 | 内容 | 字数（上限） |
| --- | --- | --- |
| 名前 | あさじたくレース - 朝の支度を見える化 | 20（30） |
| サブタイトル | きょうだいの「あと何こ」を1画面で | 17（30） |
| 1 番目のカテゴリ | ライフスタイル | — |
| 2 番目のカテゴリ | 教育 | — |
| 価格 | 無料（広告・アプリ内課金なし） | — |
| 端末 | iPhone と iPad（iOS 18 以上） | — |

ホーム画面の名前は「あさじたくレース」のまま。「子ども向け」カテゴリには入れない（ふわふわシマエナガと同じ）。設定と購入の判断は大人がするアプリのため。

## 2. プロモーション用テキスト（170 字まで。今 81 字）

「早くして」を、画面に代わってもらいませんか。やることの残りと、家を出るまでの時間が、きょうだい全員分ならんで見えます。比べる相手は、前の自分。順位は出しません。

## 3. 説明文（4000 字まで。今 635 字）

朝の7時台。「着替えた？」「歯みがきは？」「もう出るよ」。
毎朝同じ声かけに、少し疲れていませんか。

あさじたくレースは、子どもが自分の残りを見て動けるようにする、朝の支度のアプリです。iPadやiPhoneをリビングに置いて使えます。

【きょうだい全員が、1つの画面に】
1人ずつの進み具合が、色のちがう棒で並びます。「あと3こ」と、家を出るまでの残り時間が、離れていても見えます。

【順位は出しません】
比べるのは、自分のペースと、前に走った日の自分だけ。始める時刻と準備の時間は、子どもごとに決められます。年下の子が毎日負けてしまうことはありません。

【使い方】
1. 大人が、子どもの名前・やること・始める時刻・家を出る時刻を決める
2. 朝、子どもが自分の名前を押す
3. 終わったものを1つずつ押す
4. 全部できたらゴール。かかった時間と、前に走った日の自分との差が出る

【子どもが使いやすいように】
・子どもの画面は、ひらがな中心の大きな文字
・押し間違えても、もう一度押せば戻せます
・設定は、足し算に答えてから開きます
・朝の支度の間は、画面が自動で消えません

【知っておいてほしいこと】
・登録できる子どもは3人までです。1人でも使えます
・1台の画面を家族で見る形です。ほかの端末とは記録を合わせられません
・音や通知は出しません
・通信はしません。名前も記録も端末の中だけに残ります
・広告、アプリ内課金、アカウント登録はありません

## 4. キーワード（100 字まで、カンマ区切り。今 93 字）

子供,準備,身支度,朝ごはん,着替え,歯磨き,登校,登園,小学生,幼児,保育園,幼稚園,やること,リスト,タイマー,時間,習慣,声かけ,家族,兄弟,育児,お支度ボード,チェック表,早起き

## 5. スクリーンショット（2026-12-29 に撮った）

`docs/store/screenshots/` にある。iPhone 6.9 インチ（1320x2868）と iPad 13 インチ（2064x2752）の 4 枚ずつ。`screenshots` ワークフローが GitHub の Mac で本物の画面を撮り、一言を付けてコミットする（撮影だけに使うアプリは `app/StoreShots/`、設定は `app/screenshots.yml`。配信するアプリには入らない）。名前や記録は架空の見本。画面を変えた版を出す前に撮り直す。

| 順 | 一言 | 画面 |
| --- | --- | --- |
| 1 | きょうだいの「あと何こ」が1画面に | きょうのレース（3人） |
| 2 | 終わったら、自分で押す | じゅんび |
| 3 | くらべるのは、前の自分 | ゴール |
| 4 | やることも時刻も、子どもごとに | 設定（子どもを直す） |

## 6. 夜間の改善に合わせて直した所（2026-12-29）

| イシュー | 直した所 |
| --- | --- |
| #14 全部戻したら始めた時刻も消す | ページの「よくある質問」に「さわっただけで始まってしまった」を足した |
| #18 7 日以内の前にゴールした日と比べる | 「きのうの自分」を「前の自分」に広げた。プロモーション・説明文・画像の一言・ページの使い方と「前の日との差が出ない」・審査メモ |

## 7. 年齢区分の質問の答え

暴力・性的な内容・ギャンブル・Web の自由な閲覧・ユーザー同士のやりとり・位置情報の共有・広告・課金は、どれも「なし／いいえ」。保護者による制限の機能（ペアレンタルコントロール）も「いいえ」。設定の前の足し算は、子どもの見る内容を制限するものではないため。見込みは 4+。子どもの名前は端末の中だけで、外に出ない。

ここに書いていない質問（年齢確認の仕組み・下品な言葉・恐怖・出会い系・医療の情報・コンテストなど）も、すべて「なし／いいえ」で答えた（2026-12-29 shinya がカードで決定）。結果は 4+。

## 8. App のプライバシー

「データを収集していない」。通信も計測も外部の SDK も無い。`app/AsaJitakuRace/PrivacyInfo.xcprivacy` とも合う。

## 9. URL（2026-12-29 に公開）

| 項目 | URL |
| --- | --- |
| サポート | https://es0612.github.io/AsaJitakuRace/ |
| プライバシーポリシー | https://es0612.github.io/AsaJitakuRace/privacy-policy.html |

元のファイルは `docs/store/site/`。公開しているのは `gh-pages` ブランチに置いた同じ中身。直すときは、両方をそろえる。

## 10. 配信の設定（さかいめにそろえた）

| 項目 | 内容 |
| --- | --- |
| 配信する国 | 中国本土を外した全部（画面は日本語だけ） |
| 公開のしかた | 審査に通った後、手動で公開 |
| 第三者のコンテンツ | 含まない |
| 著作権 | 2026 AsaPapaLab |
| サインイン | 不要 |
| Mac・Vision Pro での配信 | しない |
| 版 | 1.0 (4)（main の 7ec5d49） |

## 11. 決めたことと、残っていること

- iPad で、設定に入る足し算の「設定をひらく」が 1 回目に効かないことが、画像を撮る自動操作で 2 回あった（2026-12-29）。shinya が 1.0 を触って「問題なし」と答えたので、そのまま出した。
- 「家を出る時刻」が、撮影用の自動合わせのときだけ別の時刻で残ったことがある。原因は未確認。指に近い動きでは、実機で 15 回とも正しく残った。
- ダークモードで見出しが読めなかったので、明るい表示に固定してから出した（#34）。
- 「子ども向け」カテゴリには入れなかった。入れると、対象年齢の設定と、子ども向けの決まりの審査が加わる。
- iPad にも出した（リビングに置く使い方が中心のため）。iPad の見え方はシミュレータで確かめた。
- 最初の版は無料で、課金は入れなかった（今のコードに課金が無いため）。`docs/concept.md` の「売り方（仮）」の買い切りは、出した後に決める。

## 12. 審査のためのメモ

最初から使い方を入れ、実機の画面収録（2 分 8 秒、iPhone 16 Pro・iOS 27.3.1）も付けた。収録は、提出したビルドと同じコードから作った撮影用の版で撮り、審査メモの最後に英語でそう書いた。

> Asajitaku Race (あさじたくレース, "morning routine race") shows how far each child in a family has got with their morning routine, on one shared screen. Adults set it up, and children tap each task when it is done. No sign-in is needed.
>
> How to use:
> 1. On first launch, tap "こどもを とうろくする" (register a child). Settings opens directly because no child is registered yet.
> 2. Set "家を出る時刻" (time to leave), then tap "子どもを足す" (add a child). Enter any name, tap a few templates under "ひな形から足す" (add from templates), and tap "保存" (save). Close settings.
> 3. On the main screen, tap the child's row, then tap each task. Tapping again undoes it.
> 4. When every task is done, the goal screen shows the elapsed time and the difference from the last day the child finished within the past 7 days (yesterday, if they finished then). If there is no such day, for example on first use, a message about tomorrow is shown instead.
> 5. After a child is registered, the gear button asks an addition question before opening settings.
>
> There is no ranking between children. Each child is compared only with their own planned pace and their own earlier days.
>
> The screen is kept awake only from 30 minutes before the earliest start time until 15 minutes after the time to leave, and stops once every child has finished.
>
> Privacy: The app makes no network connections. Children's names, tasks, and records stay on the device and are never sent to the developer or anyone else. The app is not submitted to the Kids category.
>
> External services: None. The app uses only Apple frameworks (SwiftUI and SwiftData). There are no third-party SDKs, servers, analytics, ads, in-app purchases, or AI services. The app works the same in every region, and its interface is in Japanese.
