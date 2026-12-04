<script type="application/json" def>
{
  "navigationBarTitleText": "Claude",
  "description": "사용자의 Claude Code 작업 세션에 대해 묻거나 지시·승인할 때 여는 카드. 사용자가 한 말을 Mac 으로 보내고, Mac 이 정리한 세션 현황과 결과를 보여 준다. 클로드, Claude, 클로드 코드, 코딩 세션, 작업 세션, 세션 현황, 승인 요청 이야기가 나오면 쓴다.",
  "schema": {
    "data": {
      "type": "object",
      "properties": {
        "utterance": {
          "type": "string",
          "minLength": 1,
          "description": "사용자가 방금 한 말 원문 그대로. 요약·번역·수정하지 말 것. 비어 있으면 안 된다."
        },
        "session": {
          "type": "string",
          "description": "사용자가 언급한 세션·프로젝트 이름(예: nordic, marketing). 언급이 없으면 빈 문자열."
        },
        "action": {
          "type": "string",
          "enum": ["status", "ask", "approve", "deny"],
          "description": "status: 현황 묻기, ask: 세션에 지시·질문 전달, approve: 승인, deny: 거부"
        }
      },
      "required": ["utterance"]
    }
  }
}
</script>

<script setup>
// 대화 카드: 내장 AI 가 넘겨준 말을 Mac 브리지로 보내고, 돌아오는 마크다운을 스트리밍으로 보여 준다.
const BASE_URLS = ['http://100.124.106.0:3142', 'https://mufin-macstudio.tail82f044.ts.net'];
const VERSION = 'card-1';

export default {
  data: {
    md: '',
    streaming: true,
  },

  onLoad(query) {
    const q = query || {};
    const body = {
      utterance: typeof q.utterance === 'string' ? q.utterance : '',
      session: typeof q.session === 'string' ? q.session : '',
      action: typeof q.action === 'string' ? q.action : '',
    };
    this.setData({ md: '**Mac 에 묻는 중…**\n\n' + (body.utterance || '') });
    this.ask(body);
  },

  async ask(body) {
    let lastErr = null;
    for (const base of BASE_URLS) {
      let res;
      try {
        res = await fetch(base + '/poc/ask', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'X-Alive-Version': VERSION },
          body: JSON.stringify(body),
          timeout: 20000,
        });
      } catch (e) {
        lastErr = e;
        continue;
      }
      if (!res.ok) {
        this.setData({ md: '**Mac 응답 오류** ' + res.status, streaming: false });
        return;
      }
      try {
        let md = '';
        if (typeof res.textStream === 'function') {
          for await (const chunk of res.textStream()) {
            md += chunk;
            this.setData({ md });
          }
        } else {
          md = await res.text();
          this.setData({ md });
        }
        this.setData({ streaming: false });
      } catch (e) {
        this.setData({ md: '**읽기 실패** ' + ((e && e.message) || ''), streaming: false });
      }
      return;
    }
    this.setData({ md: '**Mac 에 연결할 수 없음**\n\n' + ((lastErr && lastErr.message) || ''), streaming: false });
  },
};
</script>

<page>
  <view class="card">
    <text class="head">Claude · 세션</text>
    <streamdown class="md" content="{{ md }}" streaming="{{ streaming }}" color="#40ff5e" font-size="15"></streamdown>
  </view>
</page>

<style>
.card {
  width: 100%;
  min-height: 120px;
  padding: 10px 14px;
  box-sizing: border-box;
  background: #000000;
  color: #40ff5e;
  display: flex;
  flex-direction: column;
}
.head {
  font-size: 12px;
  color: rgba(64, 255, 94, 0.6);
  margin-bottom: 4px;
}
.md {
  width: 100%;
}
</style>
