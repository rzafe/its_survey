# Health Form Questions Reference

Source:
- `lib/views/survey_form/health/health_form_view.dart`
- `lib/views/survey_form/health/components/health_family_member_dialog.dart`
- `lib/views/survey_form/health/components/health_form_options.dart` (choice constants)

This file lists the rendered survey questions, their choices, and the visibility checks tied to them, with extra focus on the family section and family member flow.

## Step 1: Pangunahing Impormasyon

### Respondent Profile
- `First Name` — free text
- `Middle Name` — free text
- `Last Name` — free text
- `Kasarian` (`healthGenderOptions`)
  - MALE
  - FEMALE
  - LGBTQIA+
- `Pangalan ng Punong Sambahayan` — free text
- `Araw ng Kapanganakan (MM/DD/YYYY)` — date picker
- `Edad` — numeric (auto-computed from birthdate)
- `Email Address` — free text
- `Contact Number` — free text
- `Ethnicity` (`healthEthnicityOptions`)
  - TAGALOG
  - KAPAMPANGAN
  - ILOCANO
  - BICOLANO
  - BISAYA
  - CEBUANO
  - HILIGAYNON / ILONGGO
  - WARAY
  - PANGASINENSE
  - MARANAO / MORO
  - INDIGENOUS PEOPLES (IP)
  - OTHERS
- `Civil Status` (`healthCivilStatusOptions`)
  - SINGLE
  - MARRIED
  - WIDOWED
  - DIVORCED
  - SEPARATED
  - ANNULLED
  - LIVE-IN
  - UNKNOWN
- `Relihiyon` (`healthReligionOptions`)
  - ROMAN CATHOLIC
  - IGLESIA NI CRISTO
  - ISLAM
  - PROTESTANT
  - EVANGELICAL / BORN AGAIN
  - SEVENTH-DAY ADVENTIST
  - JEHOVAH'S WITNESSES
  - AGLIPAYAN
  - NONE
  - OTHERS
  - Show `Other Religion` only when religion is `OTHERS` or `Iba pa`.
- `Valid Government ID` (`healthValidIDOptions`)
  - Philippine National ID (PhilSys ID / PhilID)
  - Philippine Passport
  - Driver's License (LTO)
  - UMID Card (SSS / GSIS)
  - PRC ID (Professional Regulation Commission)
  - Postal ID (PHLPost)
  - Voter's ID (COMELEC)
  - OWWA ID (for OFWs)
  - SSS ID / GSIS eCard
  - PhilHealth ID
  - Others
  - Show `Other Valid Government ID` only when selected ID is `Others`.
  - Show `Government ID Number` when any valid government ID is selected.

### Address Details
- `Purok / Sitio` — free text
- `Barangay` — dropdown, dynamically loaded from `BarangayListCubit` for `MARILAO`.
  - Disabled while barangay list status is `initial` or `loading`.
  - Placeholder shows `Select Barangay` when items have loaded; otherwise the loading/failure placeholder is shown.
- `Kumpletong Address` — free text

### Voter Registration Status & Details
- `Ikaw ba ay isang rehistradong botante?` (`healthYesNoOptions`)
  - Oo
  - Hindi
  - Show `Kung oo, saan ka rehistrado bilang botante?` only when answer is `Oo`.
- `Kung oo, saan ka rehistrado bilang botante?` (`healthWhereRegisVoterOptions`)
  - Marilao
  - Outside Marilao
  - Show `Where Outside Marilao` only when voter location is `Outside Marilao`.

### Educational Background
- `Highest Educational Attainment` (`healthEducationOptions`)
  - NO FORMAL EDUCATION
  - ELEMENTARY LEVEL
  - ELEMENTARY GRADUATE
  - ALS ELEMENTARY LEVEL
  - ALS ELEMENTARY PASSER
  - HIGH SCHOOL LEVEL
  - HIGH SCHOOL GRADUATE
  - ALS SECONDARY LEVEL
  - ALS SECONDARY PASSER
  - VOCATIONAL GRADUATE
  - COLLEGE LEVEL
  - COLLEGE GRADUATE
  - MASTERS LEVEL
  - MASTERS GRADUATE
  - DOCTORATE LEVEL
  - DOCTORATE GRADUATE
- `Schooling Status` (`healthSchoolingStatusOptions`, radio group with no visible title text)
  - In School
  - Out of School
- `Elementary School Name` — free text
- `ALS Elementary School Name` — free text
- `Highschool School Name` — free text
- `ALS Secondary School Name` — free text
- `College / Course` — free text
- `College School Name` — free text

Education field checks in `health_form_view.dart`:
- Show `Elementary School Name` when education level is elementary or above, except when current logic is limited to college-only flow.
- Show `ALS Elementary School Name` when education level is ALS elementary or above, except when current logic is limited to college-only flow.
- Show `Highschool School Name` when education level is high school or above, except when current logic is limited to college-only flow.
- Show `ALS Secondary School Name` when education level is ALS secondary or above, except when current logic is limited to college-only flow.
- Show `College / Course` and `College School Name` only when computed education field level is `5`.

## Step 2: Tungkol sa Tirahan

- `1. Ilang taon na kayong naninirahan ng inyong pamilya dito sa Bayan ng Marilao?` (`healthYearsInMarilaoOptions`)
  - 1 buwan
  - 2 buwan
  - 3 buwan
  - 4 buwan
  - 5 buwan
  - 6 buwan
  - 7 buwan
  - 8 buwan
  - 9 buwan
  - 10 buwan
  - 11 buwan
  - 1-5 taon
  - 6-10 taon
  - Higit sa 10 taon
- `2. Ang bahay na inyong tinitirhan ay:` (`healthHousingTenureOptions`)
  - Sariling pagmamay-ari
  - Inuupahan
  - Nakikitira
  - Informal settler (ilog, creek, canal, estero)
  - Informal settler sa lupang hindi pag-aari
  - Iba pa
  - Show `Iba pa, pakilagay` only when housing tenure is `Iba pa`.
- `3. Uri ng bahay` (`healthHouseTypeOptions`)
  - Bungalow
  - 2 storey or more
  - Row house
  - Condominium
  - Multi-generational
- `4. Ilan ang kwarto?` — numeric (max 5 digits)
- `5. Ilan ang fire extinguisher sa bahay?` — numeric (max 5 digits, label `Bilang ng fire extinguisher`)
- `6. Ang inyong tirahan ba ay nasa delikadong lugar?` (`healthHazardOptions`)
  - Baha
  - Sunog
  - Wala
- `7. Mayroon bang sariling palikuran?` (`healthOwnToiletOptions`)
  - Meron
  - Wala
  - Pinaghahatian
- `8. Saan gawa ang bahay na tinitirahan?` (`healthHouseMaterialOptions`)
  - Kubo
  - Gawa sa light materials
  - Gawa sa semento
  - Halo-halo
- `9. Mayroon bang kuryente sa bahay?` (`healthMeronWalaOptions`)
  - Meron
  - Wala
  - Show `9.1 Kung meron, kayo ba ay may sariling` only when answer is `Meron`.
- `9.1 Kung meron, kayo ba ay may sariling` (`healthElectricityMeterOptions`)
  - Metro
  - Submeter
- `10. Mayroon bang sariling suplay ng tubig sa iyong tinitirhan?` (`healthMeronWalaOptions`)
  - Meron
  - Wala
  - Show `10.1 Kung meron, saan nagmumula ang tubig?` only when answer is `Meron`.
- `10.1 Kung meron, saan nagmumula ang tubig?` (`healthWaterSourceOptions`)
  - Gripo
  - Poso / deepwell
  - Rasyon ng tubig
  - Ilog / sapa
  - Iba pa
  - Show `Iba pa, pakilagay` only when water source is `Iba pa`.
- `11. Mayroon bang internet sa bahay?` (`healthMeronWalaOptions`)
  - Meron
  - Wala

## Step 3: Tungkol sa Pinansyal at Kabuhayan

### Employment Details
- `1. Ikaw ba ay may trabaho?` (`healthEmploymentStatusOptions`)
  - Empleyado
  - Walang trabaho
  - Naghahanap ng trabaho
  - Sariling hanapbuhay
  - Pagsasaka
  - Pangingisda
  - Barangay Volunteer
  - Freelancer
  - Work from Home
  - Employment detail block (`1.1`–`1.5`) is shown only when status is not:
    - `Walang trabaho`
    - `Naghahanap ng trabaho`
    - `Sariling hanapbuhay`
    - `Pagsasaka`
    - `Pangingisda`
    - `Barangay Volunteer`
- `1.1 Ano ang katayuan ng iyong trabaho?` (`healthWorkStatusOptions`)
  - Permanente
  - Kontraktwal
- `1.2 Saan ang iyong trabaho?` (`healthWorkLocationOptions`)
  - Pribado
  - Gobyerno
- `1.3 Ano ang iyong posisyon` — free text
- `1.4 Pangalan ng Employer` — free text
- `1.5 Address ng Employer` — free text
- `1.6 Para sa mga skilled worker` — checklist (`healthSkilledWorkerOptions`)
  - Electrician
  - Plumber
  - Welder
  - Carpenter
  - Mason
  - Heavy Equipment Operator
  - HVAC Technician
  - Automotive Mechanic
  - Iba pa
  - Show `Iba pang skilled worker type` only when checklist includes `Iba pa`.

### Sector, Aid, and Income
- `2. Pangunahing sektor na kinabibilangan` (`healthPrimarySectorOptions`)
  - 4Ps
  - Senior Citizen
  - Solo Parent
  - PWD
  - OFW
  - Fisherfolk
  - Farmer
  - LGBTQIA+
  - TODA
  - Indigenous People
  - Out-of-school youth
  - Others
  - Show `Iba pa, pakilagay` only when sector is `Iba pa` or `Others`.
  - Show `Rehistrado ba sa napiling sektor?` only when `healthSectorRequiresRegistration(...)` returns true. Registrable sectors (`healthRegistrableSectors`): `Senior Citizen`, `Solo Parent`, `PWD`, `OFW`, `Fisherfolk`, `Farmer`, `TODA`.
  - Show `ID number` only when sector registration is required and answer is `Oo`.
- `Rehistrado ba sa napiling sektor?` (`healthYesNoOptions`)
  - Oo
  - Hindi
- `3. May natatanggap ka bang ayuda mula sa gobyerno?` — checklist (`healthGovernmentAidOptions`)
  - Wala
  - 4Ps
  - AICS
  - SAP
  - SSS Pension
  - GSIS Pension
  - Solo Parent Allowance
  - Social Pension (Senior)
  - Iba pa
  - Show `Iba pang ayuda` only when checklist includes `Iba pa`.
- `4. Kasapi ba sa mga sumusunod na organisasyon?` — checklist (`healthOrganizationOptions`)
  - AFGBMTS FACULTY AND EMPLOYEES MULTIPURPOSE COOPERATIVE
  - ALEGRIA LIFESTYLE RESIDENCES HOMEOWNERS ASSOCIATION, INC.
  - AMATEUR SIGNAL OF THE PHILIPPINES INC.
  - APAWAN VILLAGE HOMEOWNERS ASSOCIATION, INC.
  - APAWAN VILLAGE HOMEOWNERS ASSOCIATION, INC. PHASE II
  - APAWAN VILLAGE HOMEOWNERS ASSOCIATION, INC. PHASE III
  - APAWAN VILLAGE HOMEOWNERS ASSOCIATION, INC. PHASE IV
  - ASOSASYON NG MGA MAGKAKAPIT-BAHAY SA MARRIMEL INC.
  - ASSOCIATION OF PRIVATE SCHOOLS IN MARILAO, INC.
  - BAGONG ANYONG BUHAY (BANYOHAY) CONSUMERS COOPERATIVE
  - BULACAN FAMILY CHAPTER
  - BULACAN SPECIAL FORCE MULTIPLIER IN ACTION INC.
  - BULACAN SUPREMO EAGLES CLUB
  - CITIZENS CRIME WATCH INERNATIONALE UNIFIED FORCE AND ANTI CRIME AND CORRUPTION, INC.
  - COMMUNITY ADVISERS DEVELOPING HUMANITARIAN ATTITUDE AND MANAGEMENT
  - COUNTRYSIDE VILLE, HOMEOWNERS ASSOCIATION, INC.
  - COUNTRYSIDE VILLE, HOMEOWNERS ASSOCIATION, INC. PHASE II
  - CREATIVE GUILD OF MARILAO
  - DAMAYAN NG MGA KABABAIHAN PARA SA KAUNLARAN NG NORTHVILLE 4
  - DIVINE MERCY SHRINE MULTIPURPOSE COOPERATIVE
  - DULO MARIMEL NEIGHBORHOOD, ASSOCIATION, INC.
  - ESTRELLA HOMES MARILAO PH. 4 HOMEOWNERS ASSOCIATION, INC.
  - FEDERATION OF HARDEPA LOMA DE GATO OLDER PERSONS ASSOCIATION INC.
  - FEDERATION OF MARILAO TRICYCLE OPERATORS AND DRIVERS ASSN., INC.
  - FEDERATION OF SEÑIOR CITIZENS OF MARILAO
  - HM MULTIPURPOSE COOPERATIVE
  - INNER WHEEL CLUB OF MARILAO
  - JCROSS VILLE HOMEOWNERS ASSOCIATION, INC.
  - KABALIKAT CIVICOM ASSOCIATION, INC.
  - KABALIKAT RADIOCOM PHILIPPINES
  - KAIZEN FOUNDATION, INC.
  - KANANAY, KAAGAPAY WOMEN'S ORGANIZATION, INC.
  - KAPAKANAN NG NAGKAKAISANG PANLIPUNANG LAYUNIN GROUP INC.
  - KILUSAN NG NAKATATANDA INC.
  - KONSEHONG PAMBAYAN PARA SA KABABAIHAN NG MARILAO
  - LAMBAKEÑO SOLID RIDERS COMMUNITY GROUP INC.
  - LIAS LADIES ASSOCIATION INC.
  - LINGAP VOLUNTEER LAMBAKIN MARILAO, INC.
  - LOMA DE GATO SEÑIOR ASSOCIATION INC.
  - MAHAL NA SEÑOR MULTIPURPOSE COOPERATIVE
  - MAREJBHEL TRANSPORTATION SERVICE COOPERATIVE
  - MARILAO ASSOCIATION OF RETIRED TEACHERS
  - MARILAO FARMERS MARKETING COOPERATIVE
  - MARILAO MARKET VENDORS MULTIPURPOSE COOPERATIVE
  - MARILAO MUNICIPAL EMPLOYEES MULTI-PURPOSE COOPERATIVE (MMEMPCO)
  - MARILAO PENSIONERS ASSOCIATION INCORPORATION
  - MARILAO PUBLIC ELEMENTARY SCHOOL TEACHERS ASSOCIATION
  - MARILENYONG RAMDAM NA NAG SESERBISYO
  - MATIWASAY NA PAMUMUHAY NORTHVILLE IV-C HOMEOWNERS ASSOCIATION, INC.
  - MERALCO VILLAGE I HOMEOWNERS ASSOCIATION, INC.
  - NAGKAKAISANG MAGKAKAPITBAHAY NG MANGGAHAN INC.
  - NORTHVILLE 4A MASAGANANG BUHAY HOMEOWNERS ASSOCIATION, INC.
  - OFW PAINT PRODUCERS COOPERATIVE
  - PAGKASARARO KAN GABOS NA BICOLNON SA LOMA DE GATO INC.
  - PRENZA MULTIPURPOSE COOPERATIVE
  - PRENZA UNO VILLAGE HOMEOWNERS ASSOCIATION, INC. - PHASE 2
  - ROTARY CLUB OF MARILAO HIGHLANDS
  - SAMAHAN NG NAGKAKAISANG MANGINGISDA AT NAMAMALAISDAAN SA BAYAN NG MARILAO
  - SENIIOR CITIZENS ORGANIZATION OF HERITAGE HOMES INC.
  - SINING AT KALINANGANG MARILEÑO, INC.
  - ST. APOLONIA HOMEOWNERS ASSOCIATION
  - ST. BERNADETTE MUTIPURPOSE COOPERATIVE
  - ST. LOUIE PHASE WOMEN'S CLUB INCORPORATED
  - ST. LOUIS HOMEOWNERS ASSOCIATION, INC.
  - ST. MARTHA DECA HOMEOWNERS ASSOCIATION, INC.
  - ST. RITA WOMENS CLUB INC.
  - ST. ROSE WOMEN'S ORGANIZATION
  - STA. ROSA DECA HOMEOWNERS ASSOCIATION, INC.
  - TABING ILOG DEVELOPMENT LIVELIHOOD ASSOCIATION INC.
  - TABING-ILOG RURAL WATERWORKS COOPERATIVE AND ALLIED SERVICES
  - THE WOMEN'S CLUB OF SAINT MARTHA
  - UNITED ARCHITECTS OF THE PHILIPPINES, DEL PILAR BULACAN CHAPTER
  - UNITED HANGING BRIDGE NEIGHBORHOOD ASSOCIATION (UNHA) INC.
  - URBAN DECA HOMES MARILAO SUBDIVISION HOMEOWNERS ASSOCIATION, INC.
  - VILLA CONSUELO HOMEOWNERS ASSOCIATION, INC.
  - VILLA ROMA PHASE 7 HOMEOWNERS ASSOCIATION, INC.
  - VILLALUZ SUBDIVISION HOMEOWNERS ASSOCIATION, INC.
  - VITARICH EMPLOYEES CARE ALLIANCE MULTIPURPOSE COOPERATIVE
  - WOMEN'S EMPOWERMENT LEAGUE LAMBAKIN
  - OTHERS
  - Show `Iba pang organisasyon` only when checklist includes `OTHERS`, `Others`, or equivalent.
- `5. Kabuuang kita kada buwan:` (`healthIncomeRangeOptions`)
  - Mas mababa sa PhP 5,000
  - PhP 5,000-9,999
  - PhP 10,000-19,999
  - PhP 20,000 at higit pa

## Step 4: Tungkol sa Pamilya

### Household Roles
- `1. Ikaw ba ang household head?` (`healthYesNoOptions`)
  - Oo
  - Hindi
- `2. Ikaw ba ang family head?` (`healthYesNoOptions`)
  - Oo
  - Hindi
- `3. Ikaw ba ay may asawa?` (`healthMeronWalaOptions`)
  - Meron
  - Wala
  - Show `3.1 Pangalan ng asawa` only when answer is `Meron`.
  - Show `3.2 Kayo ba ay:` only when answer is `Meron`.
- `3.1 Pangalan ng asawa` — free text
- `3.2 Kayo ba ay:` (`healthSpouseStatusOptions`)
  - Kasal
  - Hindi kasal
  - Kinakasama
- `4. Ilan ang iyong anak?` — numeric inputs per age band
  - `0-3 YEARS OLD`
  - `4-12 YEARS OLD`
  - `13-17 YEARS OLD`
  - `18 YEARS OLD PATAAS`
- `5. Mayroon bang ipinagbubuntis?` (`healthMeronWalaOptions`)
  - Meron
  - Wala
  - Enabled only when `Kasarian` is `FEMALE` or `LGBTQIA+`.
- `6. Mayroon bang OFW sa pamilya?` (`healthMeronWalaOptions`)
  - Meron
  - Wala

### Family Members Section
- `Add Family Members` button opens the family member dialog.
- Saved entries are shown under `Family Members`.
- Each saved member shows:
  - Name
  - `Relationship to household head: ...`
  - Age
  - Gender
  - `Family Head` badge when `is_family_head` is yes-like

### Health and Needs Snapshot
- `7. May miyembro ba ng sambahayan na may malubhang karamdaman?` (`healthMeronWalaOptions`)
  - Meron
  - Wala
  - Show `7.1 Kung meron, tukuyin:` only when answer is `Meron`.
- `7.1 Kung meron, tukuyin:` — checklist (`healthIllnessOptions`)
  - High blood
  - Diabetes
  - Iba pa
  - Show `Iba pang karamdaman` only when illness selection includes `Iba pa`.
- `8. Ano ang mga pangunahing pangangailangan ng sambahayan?` — checklist (`healthPrimaryNeedOptions`)
  - Trabaho / Kabuhayan
  - Pinansyal na Tulong
  - Serbisyong Pangkalusugan
  - Suporta sa Edukasyon
  - Pabahay
  - Kapayapaan at Kaayusan
  - Iba pa
  - Limit note in UI: `Pumili ng tatlo lamang.`
  - Show `Iba pang pangangailangan` only when selected needs include `Iba pa`.

## Step 5: Review ng Sagot

Final step rendered in `health_form_view.dart`. Shows a read-only review of all prior answers and collects the closing artifacts below.

### Remarks
- `Remarks` — free text (multi-line), inside the `Remarks Details` section.

### Attachments
Section title: `Attachments` (subtitle: `Capture the required respondent and household photos`). Each entry uses the device camera via `AttachImageWidget`.
- `CAPTURE SELFIE WITH ID` — image capture (stored as `capture_selfie_with_id`).
- `CAPTURE ID` — image capture (stored as `capture_id`).
- `CAPTURE HOUSE` — image capture (stored as `capture_house`).

### Signature
- `Signature` — opens a signature pad dialog (`Add Signature`); the action button toggles between `ADD` and `UPDATE` depending on whether a signature is already saved. Placeholder text `No signature yet.` is shown when empty.

### Privacy Notice
- `Privacy Policy` consent checkbox with label `You have read and understood this Privacy Policy`.
- Tapping the `Privacy Policy` link opens the full policy dialog (Data Privacy Act of 2012 / RA 10173).
- Submission is blocked with `Please check the Privacy Policy consent.` when the box is not checked.
- Persisted as `privacy_policy_consent` (bool) and `privacy_policy_consent_at` (ISO timestamp set at consent time).

## Family Member Dialog

This dialog is launched from the family section in `health_form_view.dart`.

### Basic Information
- `First Name` — free text
- `Middle Name (Optional)` — free text
- `Last Name` — free text
- `Birthdate` — date picker
- `Age` — numeric (auto-computed)
- `Sex` (`healthGenderOptions`)
  - MALE
  - FEMALE
  - LGBTQIA+
- `Ikaw ba ang household head?` (`healthYesNoOptions`)
  - Oo
  - Hindi
- `Ikaw ba ang family head?` (`healthYesNoOptions`)
  - Oo
  - Hindi
- `Relationship to Household Head` (`healthRelationshipToHouseholdHeadOptions`)
  - HOUSEHOLD HEAD
  - SPOUSE
  - SON
  - DAUGHTER
  - FATHER
  - MOTHER
  - BROTHER
  - SISTER
  - STEPFATHER
  - STEPMOTHER
  - STEPSON
  - STEPDAUGHTER
  - GRANDFATHER
  - GRANDMOTHER
  - GRANDSON
  - GRANDDAUGHTER
  - UNCLE
  - AUNT
  - NEPHEW
  - NIECE
  - COUSIN
  - FATHER IN LAW
  - MOTHER IN LAW
  - BROTHER IN LAW
  - SISTER IN LAW
  - SON IN LAW
  - DAUGHTER IN LAW
  - PARTNER
  - GUARDIAN
  - FOSTER PARENT
  - FOSTER CHILD
  - BOARDER
  - HELPER
  - CAREGIVER
  - RELATIVE
  - NON RELATIVE
  - OTHERS
  - Show `Specify Relationship to Household Head` only when relationship is `OTHERS`.
- `Email Address` — free text
- `Mobile Number` — free text
- `Civil Status` (`healthCivilStatusOptions`) — same list as Step 1
- `Birth Place` — free text
- `Ethnicity` (`healthEthnicityOptions`) — same list as Step 1
- `Religion` (`healthReligionOptions`) — same list as Step 1
  - Show `Other Religion` only when religion is `OTHERS` or `Iba pa`.
- `Valid Government ID` (`healthValidIDOptions`) — same list as Step 1
  - Show `Other Valid Government ID` only when selected ID is `Others`.
  - Show `Government ID Number` when any valid government ID is selected.

### Voter Registration Status & Details
- `Ikaw ba ay isang rehistradong botante?` (`healthYesNoOptions`)
  - Oo
  - Hindi
  - Show `Kung oo, saan ka rehistrado bilang botante?` only when answer is `Oo`.
- `Kung oo, saan ka rehistrado bilang botante?` (`healthWhereRegisVoterOptions`)
  - Marilao
  - Outside Marilao
  - Show `Where Outside Marilao` only when voter location is `Outside Marilao`.

### Educational Background
- `Highest Educational Background` (`healthEducationOptions`) — same list as Step 1
- `Schooling Status` (`healthSchoolingStatusOptions`, radio group with no visible title text)
  - In School
  - Out of School
- `Elementary School Name` — free text
- `ALS Elementary School Name` — free text
- `Highschool School Name` — free text
- `ALS Secondary School Name` — free text
- `College/Course` — free text
- `College School Name` — free text

Education checks in the dialog:
- `showElementary` when selected education index is at least `1` and below `9`.
- `showALSElementary` when selected education index is at least `3` and below `9`.
- `showHighSchool` when selected education index is at least `5` and below `9`.
- `showALSSecondary` when selected education index is at least `7` and below `9`.
- `showCollege` when selected education index is `9` or higher.

### Financial and Livelihood
- `Occupation` — free text
- `Ikaw ba ay may trabaho?` (`healthEmploymentStatusOptions`) — same list as Step 3
- `Pangunahing sektor na kinabibilangan` (`healthPrimarySectorOptions`) — same list as Step 3
  - Show `Iba pa, pakilagay` only when sector is `Iba pa` or `Others`.
  - Show `Rehistrado ba sa napiling sektor?` only when `healthSectorRequiresRegistration(...)` returns true.
  - Show `ID number` only when sector registration is required and answer is `Oo`.
- `Kasapi ba sa mga sumusunod na organisasyon?` (`healthOrganizationOptions`) — same list as Step 3
  - Show `Iba pang organisasyon` only when checklist includes `OTHERS`, `Others`, or `Iba pa`.
- `Kabuuang kita kada buwan:` (`healthIncomeRangeOptions`) — same list as Step 3

## Family Question Checks Summary

Main family checks in `health_form_view.dart`:
- `_showSpouseFields`: spouse follow-up questions appear only when `_selectedHasSpouse == 'Meron'`.
- `_showPregnancyQuestion`: pregnancy question is enabled only when `_selectedGender == 'FEMALE'` or `_selectedGender == 'LGBTQIA+'`.
- `_showIllnessChecklist`: illness follow-up appears only when `_selectedHaveSeriousIllness == 'Meron'`.
- `_showIllnessOtherField`: illness free-text appears only when selected illness types include `Iba pa`.
- `_showNeedsOtherField`: household needs free-text appears only when selected needs include `Iba pa`.

Family member dialog checks:
- `_showRelationshipWithHHOtherField`: relationship free-text appears only when `_selectedRelationshipWithHH == 'OTHERS'`.
- `_showWhereRegisteredVoter`: voter location question appears only when `_selectedIsRegisteredVoter == 'Oo'`.
- `_showWhereOutsideMarilaoVoter`: outside-Marilao free-text appears only when `_selectedWhereRegisteredVoter == 'Outside Marilao'`.
- `_showReligionOtherField`: religion free-text appears only when religion is `OTHERS` or `Iba pa`.
- `_showValidGovernmentIdOtherField`: other ID free-text appears only when selected ID is `Others`.
- `_showGovernmentIdNumberField`: government ID number appears when any valid ID is selected.
- `_showPrimarySectorOtherField`: other sector free-text appears only when sector is `Iba pa` or `Others`.
- `_showSectorRegistration`: sector registration question appears only when the selected sector requires registration.
- `_showSectorIdNumber`: sector ID number appears only when registration is required and answer is `Oo`.
- `_showOrganizationOtherField`: organization free-text appears only when selected organizations include `OTHERS`, `Others`, or `Iba pa`.
