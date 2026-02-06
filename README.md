# Projekt_4
# SQL Projekt – Analýza mezd, cen potravin a HDP

Autor: **Lukáš Fojt**  
Předmět: Datová akademie – SQL projekt  
Rok: 2026

---

## Cíl projektu

Cílem projektu je analyzovat vývoj mezd, cen potravin a makroekonomických ukazatelů a odpovědět na pět výzkumných otázek.  
Projekt využívá veřejná data ČR a mezinárodní ekonomické statistiky.

---

## Použité datové sady

### Primární tabulky (ČR)
- **czechia_payroll** – mzdy podle odvětví  
- **czechia_food_prices** – ceny potravin  
- **czechia_price_category** – číselník kategorií potravin  
- **czechia_payroll_industry_branch** – číselník odvětví  

### Sekundární tabulky (svět)
- **countries** – doplňující informace o zemích  
- **economies** – HDP, GINI, daně, populace, fertilita, úmrtnost  

---

## Vytvořené finální tabulky

### 1) t_lukas_fojt_project_SQL_primary_final
Obsahuje:
- průměrné ceny potravin podle kategorií  
- průměrné mzdy v ČR  
- počet jednotek potraviny, které lze koupit za průměrnou mzdu  
- sjednocené roky pro ceny i mzdy  

### 2) t_lukas_fojt_project_SQL_secondary_final
Obsahuje:
- HDP, populaci, daně, GINI, fertilitu, úmrtnost  
- doplňující informace o zemích (hlavní město, měna, region_in_world)  
- Dopočtené HDP na obyvatele (gdp_per_capita).
- je tam překlep v názvu přímo v databázi. Chybí tam t. Místo mortality_under5 je tam mortaliy_under5.
  
---

## Výzkumné otázky a odpovědi

### **1️ Rostou mzdy ve všech odvětvích?**
- Ne. Analýza ukázala, že většina odvětví dlouhodobě roste, ale některá mají meziročně pokles. Jak píšu v kódu je to primárně o úhlu pohledu na interpretaci otázky.
- V programu jsou dotazi na obě varianty.
- Dopočtená mzda v předchozím roce (prev_wage).
  
---

### **2️ Kolik lze koupit mléka a chleba v prvním a posledním období?**
- v posledním sledovaném roce lze koupit více jednotek než v prvním. V prním roce šlo koupit 1257,18l mléka a 1403,97 kg chleba.
- V posledním roce šlo koupit 1317,37l mléka a 1611,26 kg chleba. První rok je rok 2026 a psolední je rok 2018.
- Růst mezd převyšuje růst cen těchto dvou základních potravin.
  
---

### **3️ Která potravina zdražuje nejpomaleji?**
- Nejpomaleji zdražovala kategorie 118101 (Cukr krystalový) respektive dokonce zlevňovala skoro o 2% ročně.
- Dopočtená cena potravi v předchozím roce (prev_price).

---

### **4 Existuje rok, kdy ceny rostly o více než 10 % rychleji než mzdy?**
- Takový rok neexistuje.
- Dopočtená cena potravi v předchozím roce (prev_price).
- Dopočtená mzda v předchozím roce (prev_wage).
- Dopočtený meziroční procentuální růst cen (yoy_price).
- Dopočtený meziroční procentuální růst mezd (yoy_wage).
- Dopočtený rozdíl mezi růstem cen a růstem mezd (diff).

---

### **5️ Má HDP vliv na změny mezd a cen potravin?**
- Ano — a velmi výrazně.

| Vztah               | Korelace   |
|---------------------|------------|
| HDP × mzdy          | **0.9194** |
| HDP × ceny potravin | **0.8853** |

Interpretace:
- růst HDP je silně spojen s růstem mezd,  
- ceny potravin rostou také, ale méně přímočaře.
- Dopočtená statistická míra síly vztahu mezi HDP a mzdami (corr_gdp_wage).
- Dopočtená statistická míra síly vztahu mezi HDP a cenami potravin (corr_gdp_price).

---

##  Obsah repozitáře

- SQL skript pro vytvoření finálních tabulek a pro zodpovězení výzkumných otázek 1–5
- README.md (tento dokument)  

---

##  Poznámka

Data v primárních tabulkách **nebyla upravována**.  
Veškeré transformace proběhly až v nově vytvořených tabulkách, jak vyžaduje zadání.
