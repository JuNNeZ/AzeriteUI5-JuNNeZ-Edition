# Azerite Health Orb

Rød health-orb i midten med en blå mana-bue til venstre og en lilla bue til en ekstra ressource til højre. Begge starter nedefra. De smalle åbninger foroven og forneden låner geometrien fra Goldpaws ORBS-logo. [Se konceptet](Concept.png).

## Hvad Goldpaw beskrev

Goldpaw bad om en tynd version af sin minimap-ring, der kunne fylde rundt om en orb med hemmelige health- eller powerværdier. Om logoet sagde han, at halvcirklerne refererede til mana og ekstra ressourcer. Logoets midte er åben. En health-orb i midten er derfor en fortolkning af logoet og samtalen om health- og mana-orbs. Hans besked angiver ingen farver eller bestemte sider til ressourcerne.

## Sådan virker det

- Health fylder kuglen nedefra via vores LibOrb. Prototypen sender health direkte til LibOrbs native StatusBar, så værdien holdes ude af v7's Lua-smoothing.
- De to buer bruger samme ringtekstur. WoW klipper dem ud fra den normaliserede procent via `Texture:SetRadialProgressBarPercent`. Venstre side viser mana. Højre side viser den aktive ikke-mana-ressource, eksempelvis energy i katteform. Ved aktiv mana står højre spor tomt i denne prototype. Side, farve og valg af ekstra ressource er vores testvalg.
- Musca-Auras rapporterer native radial visning af spillerens power under kamp på Forever build 70124. [Musca-Auras](https://github.com/dldvlpr-addons-wow/Musca-Auras/blob/main/CHANGES.md)

API'en er dokumenteret for begge klienter. [Retail](https://warcraft.wiki.gg/wiki/API:TextureBase_SetRadialProgressBarPercent) · [Forever](https://wowaddons.gg/forever-api/SimpleTextureBaseAPI)

## Test på Retail og Forever

1. Kopiér `AzeriteOrbRingProof` til klientens `Interface/AddOns` ved siden af `AzeriteUI5_JuNNeZ_Edition`, aktivér begge, og kør `/reload`.
2. Kør `/azorbproof` på en druide eller en anden figur med mana og en aktiv alternativ ressource. Tjek health i midten, mana til venstre og eksempelvis energy til højre. Sammenlign fulde buer med de smalle åbninger ved kl. 12 og kl. 6 i konceptet.
3. Tag skade og brug ressourcer. Tjek at de tre fyldninger reagerer separat. Gentag i kamp i en instans og kør `/azorbproof status`. En måler der følger en kilde markeret `secret=true` bekræfter visning af den beskyttede værdi på den klient.
4. Skift til en form med mana som aktiv ressource. Højre spor skal tømmes, mens den blå bue fortsat viser mana. Kig efter fejl i BugSack. `/azorbproof hide` skjuler prototypen.

## Offline

`Tools/Run-Elune.ps1 -Script Tools/OrbRingProof/CheckProof.lua` kører prototypen med den eksisterende LibOrb og et stubbet widget-API. `python Tools/OrbRingProof/RenderConcept.py` genskaber teksturen og konceptbilledet. Den native rendering og adfærden med rigtige hemmelige værdier kræver testen ovenfor.
