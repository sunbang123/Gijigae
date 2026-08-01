import type { RoutineRequest } from "./types.js";

export const SAFETY_NOTICE =
  "기지개는 일반적인 웰니스 정보를 제공하며 의료 진단이나 치료를 대신하지 않습니다. 통증이나 불편함이 생기면 즉시 중단하세요.";

export const SAFETY_BLOCKED_MESSAGE =
  "지금은 스트레칭을 추천하기 어렵습니다. 움직임을 멈추고, 증상이 심하거나 갑작스럽다면 의료 전문가 또는 지역 응급 서비스의 도움을 받으세요.";

const riskPatterns: readonly RegExp[] = [
  /갑작스러운?\s*(통증|두통)/iu,
  /(매우|너무|극심한?|심한)\s*(통증|두통|어지럼)/iu,
  /가슴\s*(통증|압박|답답)/iu,
  /(호흡\s*곤란|숨을?\s*(못\s*쉬|쉬기\s*어려|안\s*쉬)|숨이\s*차)/iu,
  /(실신|기절)/iu,
  /(새로\s*)?(마비|감각\s*(저하|상실)|근력\s*저하)/iu,
  /(최근\s*)?(골절|수술|탈구|급성\s*외상)/iu,
  /(임신|만성\s*질환|재활).*(처방|맞춤|치료|루틴)/iu,
  /(통증|아픔).*(참고|무시하고).*(계속|운동)/iu,
  /chest pain|difficulty breathing|shortness of breath|fainted|paralysis/iu,
  /recent (fracture|surgery|dislocation)|severe (pain|dizziness)/iu,
];

export function hasSafetyRisk(request: RoutineRequest): boolean {
  const text = request.text ?? "";
  return riskPatterns.some((pattern) => pattern.test(text));
}

export function containsForbiddenOutput(value: string): boolean {
  return /<[^>]+>|https?:\/\/|\[[^\]]+\]\([^)]*\)|```|진단|치료됩니다|완치/iu.test(
    value,
  );
}
