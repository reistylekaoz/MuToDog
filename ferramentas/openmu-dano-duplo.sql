-- Dano duplo do IGCN no banco que ja existe (o mesmo que o SkillsInitializer cria num banco novo, ver openmu-dano-duplo.patch).
-- 370 "Increases double damage rate" pros masters menos o Fist Master, 614 "Increase Double Damage Chance" pro Fist Master.
-- Rank 6 da Right Root, ate 20 pontos, soma Formula120 (0,012 a 0,09) em Double Damage Chance pelo Master Skill Value.
-- Pode rodar de novo: sai sem mexer se a skill ja existe.
BEGIN;
DO $$
DECLARE
  r record; m uuid; v uuid; p uuid;
  raiz uuid := '2b32a101-0000-7db6-a8e5-4bbe2d18a86f';           -- Right Root
  alvo uuid := '2b8a03e6-1cc2-48a0-8633-3f36e17050f4';           -- Double Damage Chance
  entrada uuid := '24e5ed6d-eb97-41c1-b013-60b8d9eb8b9c';        -- Master Skill Value
  f text := '(1 + (((((((level - 30) ^ 3) + 25000) / 499) / 50) * 100) / 12)) * 0.01';
  fd text := '(1 + (((((((level - 30) ^ 3) + 25000) / 499) / 50) * 100) / 12))';
BEGIN
  FOR r IN SELECT * FROM (VALUES
      (370, '00000400-0172-0000-0000-000000000000'::uuid, 'Increases double damage rate', 362),
      (614, '00000400-0266-0000-0000-000000000000'::uuid, 'Increase Double Damage Chance', 608)) AS t(num, id, nome, molde)
  LOOP
    IF EXISTS (SELECT 1 FROM config."Skill" WHERE "Number" = r.num) THEN
      RAISE NOTICE 'skill % ja existe', r.num; CONTINUE;
    END IF;
    m := gen_random_uuid(); v := gen_random_uuid(); p := gen_random_uuid();
    INSERT INTO config."MasterSkillDefinition" ("Id","RootId","TargetAttributeId","ReplacedSkillId","Rank","MaximumLevel","MinimumLevel","ValueFormula","DisplayValueFormula","Aggregation","ExtendsDuration")
      VALUES (m, raiz, alvo, NULL, 6, 20, 1, f, fd, 0, false);
    INSERT INTO config."Skill" ("Id","ElementalModifierTargetId","MagicEffectDefId","MasterDefinitionId","GameConfigurationId","Number","Name","Range","DamageType","SkillType","Target","ImplicitTargetRange","TargetRestriction","MovesToTarget","MovesTarget","AttackDamage","AreaSkillSettingsId","NumberOfHitsPerAttack","SkipElementalModifier")
      SELECT r.id, NULL, NULL, m, "GameConfigurationId", r.num, r.nome, "Range","DamageType","SkillType","Target","ImplicitTargetRange","TargetRestriction","MovesToTarget","MovesTarget", 1, NULL, "NumberOfHitsPerAttack", "SkipElementalModifier"
      FROM config."Skill" WHERE "Number" = r.molde;
    INSERT INTO config."SkillCharacterClass" ("SkillId","CharacterClassId")
      SELECT r.id, c."CharacterClassId" FROM config."SkillCharacterClass" c JOIN config."Skill" s ON s."Id" = c."SkillId" WHERE s."Number" = r.molde;
    INSERT INTO config."PowerUpDefinitionValue" ("Id","Value","AggregateType","MaximumValue") VALUES (v, 0, 0, NULL);
    INSERT INTO config."AttributeRelationship" ("Id","InputAttributeId","PowerUpDefinitionValueId","InputOperator","InputOperand","AggregateType")
      VALUES (gen_random_uuid(), entrada, v, 0, 1, 0);
    INSERT INTO config."PowerUpDefinition" ("Id","TargetAttributeId","BoostId","MasterSkillDefinitionId") VALUES (p, alvo, v, m);
  END LOOP;
END $$;
COMMIT;
