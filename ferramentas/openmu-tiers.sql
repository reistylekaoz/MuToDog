-- Tiers dos excelentes (04/11/2026), no banco que ja existe. Vai junto com ferramentas/openmu-tiers.patch.
-- 1) linhas excelentes e de asa de antes viram Raro (tier 3 no Level do ItemOptionLink)
-- 2) sem teto em Attack Speed e Magic Speed (era 200)
-- 3) detector de speedhack desligado (o Murilo pediu: velocidade "meio que ilimitada" por enquanto)
BEGIN;
UPDATE data."ItemOptionLink" l SET "Level" = 3
  FROM config."IncreasableItemOption" o
  WHERE o."Id" = l."ItemOptionId"
    AND o."OptionTypeId" IN ('6487c498-58e0-48e5-b409-35d7598313fc', '55cb57a7-4fc6-47bb-9fee-84e6c4ebce95')
    AND l."Level" NOT BETWEEN 1 AND 5;
UPDATE config."AttributeDefinition" SET "MaximumValue" = NULL WHERE "Id" IN ('bacc1115-1e8b-4e62-b952-8f8ddb58a949', 'ae32aa45-9c18-43b3-9f7b-648fd7f4b0ad');
UPDATE config."PlugInConfiguration" SET "IsActive" = false WHERE "TypeId" = 'a95a8d2f-a0c3-442e-995c-005b5c1b42d2';
COMMIT;
