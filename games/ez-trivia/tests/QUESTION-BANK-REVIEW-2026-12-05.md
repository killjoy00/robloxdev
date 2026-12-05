# EZ Trivia existing question bank: owner review only

**December 5, 2026.** Baseline commit `61a00f1556f869cea270edbf822c7afa10d85a01`. No original prompts, answer choices, answers, explanations, IDs, or selection rules have been changed by this review.

## Coverage and limits

- All 4,760 original text rows in 17 source modules parsed successfully. Four answer choices, valid indexes, distinct choices, unique IDs and normalized unique prompts passed.
- Targeted screening below: 158 distinct candidates. A match may occur only in a distractor or explanation and may be a false positive. This is not an automatic maturity rating or an exhaustive fact-check; the earlier broader Luau inventory of all 5,121 questions identified 773 keyword leads, including many substring matches. The generated 241 flag and 120 visual diagram questions are not included in this text-row screen; existing CI validates visual raster and answer construction, not current geopolitical accuracy.
- Owner should decide individual changes after reviewing the full original question, answer choices and explanation in the linked source. No removals, exclusions or substitutions authorized by this report.

## First decisions

| ID / original source | Existing prompt | Keyed answer | Reason to review |
|---|---|---|---|
| [food-easy-9](../src/server/Questions/FoodDrink.luau) | Which drink is made from fermented grapes? | Wine | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [food-medium-16](../src/server/Questions/FoodDrink.luau) | Which of these is a fortified wine? | Port | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [food-medium-47](../src/server/Questions/FoodDrink.luau) | Which red grape is a principal variety in Champagne? | Pinot Noir | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [food-medium-60](../src/server/Questions/FoodDrink.luau) | Which cooling spice gives many gin recipes their signature pine-like character? | Juniper berries | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [food-medium-v7-64](../src/server/Questions/FoodDrink.luau) | Which traditional Italian dessert is made by gently thickening sweet wine and egg yolks while whisking? | Zabaglione | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [food-hard-28](../src/server/Questions/FoodDrink.luau) | What is 'lees' in winemaking? | Sediment of dead yeast and grape solids | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [food-hard-51](../src/server/Questions/FoodDrink.luau) | What type of beer is a traditional Berliner Weisse? | Tart wheat beer | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [geography-easy-9](../src/server/Questions/Geography.luau) | Which country has the most people? | India | Population ranking is time-dependent; date and source the claim. |
| [geography-medium-42](../src/server/Questions/Geography.luau) | Which African country has the largest population? | Nigeria | Population ranking is time-dependent; date and source the claim. |
| [mythology-medium-5](../src/server/Questions/MythologyLegends.luau) | Which Greek god is associated with wine? | Dionysus | Direct alcohol-related subject; consider intended audience and whether this is appropriate educational context. |
| [videoGames-easy-6](../src/server/Questions/VideoGames.luau) | Which game is built around mining and placing blocks? | Minecraft | Both Minecraft and Terraria support mining and placing blocks; multiple plausible choices. |
| [videoGames-easy-14](../src/server/Questions/VideoGames.luau) | Which game character is a treasure-hunting archaeologist? | Lara Croft | Loose use of archaeologist makes other adventure characters plausible; specify the intended franchise or qualification. |

## Complete targeted candidate inventory (158)

Review the exact original source rather than automatically excluding the question. Topic flags are based on all visible text (prompt, four choices, explanation); general historical, scientific or literary mentions often are appropriate. Sensitive-event items are referenced by ID only to avoid unnecessary reproduction of details.

| ID / original source | Category | Review tags | Existing prompt (when appropriate) |
|---|---|---|---|
| [animals-medium-2](../src/server/Questions/Animals.luau) | Animals | violence | What is a group of crows called? |
| [animals-medium-36](../src/server/Questions/Animals.luau) | Animals | mature | What can incubation temperature influence in many crocodilian eggs? |
| [art-easy-4](../src/server/Questions/ArtArchitecture.luau) | ArtArchitecture | violence | See original source; sensitive historical/fictional event context. |
| [basketball-easy-18](../src/server/Questions/Basketball.luau) | Basketball | violence | What is the tallest position usually called? |
| [basketball-easy-v6-76](../src/server/Questions/Basketball.luau) | Basketball | violence | What does a player do when making a layup? |
| [basketball-medium-6](../src/server/Questions/Basketball.luau) | Basketball | violence | Which position is traditionally the team's best outside shooter? |
| [basketball-medium-17](../src/server/Questions/Basketball.luau) | Basketball | violence | What does a 'technical foul' penalize? |
| [basketball-medium-18](../src/server/Questions/Basketball.luau) | Basketball | volatile | What is 'zone defense'? |
| [basketball-medium-43](../src/server/Questions/Basketball.luau) | Basketball | violence | What is a pump fake? |
| [basketball-medium-v7-55](../src/server/Questions/Basketball.luau) | Basketball | violence | What advantage does a post player try to gain by sealing a defender on their back? |
| [basketball-medium-v7-60](../src/server/Questions/Basketball.luau) | Basketball | violence | Which skill made Bill Laimbeer an unusual starting center for Detroit compared with many centers of his era? |
| [basketball-medium-v7-65](../src/server/Questions/Basketball.luau) | Basketball | violence | What does a ball handler do when they reject a screen? |
| [basketball-medium-v7-77](../src/server/Questions/Basketball.luau) | Basketball | violence | Which move starts with a player facing away from the basket and rotating to face it with the ball? |
| [basketball-hard-5](../src/server/Questions/Basketball.luau) | Basketball | violence | Which statistic measures points produced per 100 possessions? |
| [basketball-hard-6](../src/server/Questions/Basketball.luau) | Basketball | violence | What does 'true shooting percentage' account for that field goal percentage does not? |
| [basketball-hard-11](../src/server/Questions/Basketball.luau) | Basketball | violence | What does the term 'usage rate' estimate? |
| [basketball-hard-27](../src/server/Questions/Basketball.luau) | Basketball | violence | What is 'the two-for-one' strategy? |
| [basketball-hard-28](../src/server/Questions/Basketball.luau) | Basketball | violence | What is 'small ball'? |
| [basketball-hard-35](../src/server/Questions/Basketball.luau) | Basketball | violence | What is a 'short roll' after setting a ball screen? |
| [basketball-hard-36](../src/server/Questions/Basketball.luau) | Basketball | violence, fear | What is a 'ghost screen'? |
| [basketball-hard-v7-68](../src/server/Questions/Basketball.luau) | Basketball | substance | Who was San Antonio’s Finals MVP in 2014 after the Spurs beat the Miami Heat? |
| [literature-easy-13](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | violence | Who narrates To Kill a Mockingbird as an adult looking back on childhood? |
| [literature-easy-42](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | fear | Who wrote A Christmas Carol? |
| [literature-easy-v7-76](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | violence | Which fictional detective investigates the crime in Agatha Christie’s Murder on the Orient Express? |
| [literature-medium-2](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | violence | Which character is the troubled student at the center of Crime and Punishment? |
| [literature-medium-10](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | violence | See original source; sensitive historical/fictional event context. |
| [literature-hard-14](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | mature | What unusual span does the title character's life cover in Virginia Woolf's Orlando? |
| [literature-hard-v6-66](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | violence | Which play contains a performance called “The Mousetrap” within its larger action? |
| [literature-hard-76](../src/server/Questions/BooksLiterature.luau) | BooksLiterature | violence | Whose work is “To Kill a Mockingbird”? |
| [food-easy-9](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | Which drink is made from fermented grapes? |
| [food-medium-15](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What is the Maillard reaction responsible for? |
| [food-medium-16](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | Which of these is a fortified wine? |
| [food-medium-37](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What forms the base of a classic beurre blanc sauce? |
| [food-medium-46](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What is the point of deglazing a pan? |
| [food-medium-47](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | Which red grape is a principal variety in Champagne? |
| [food-medium-57](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | Which Japanese condiment is a fermented paste often made from soybeans and kōji? |
| [food-medium-60](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | Which cooling spice gives many gin recipes their signature pine-like character? |
| [food-medium-v7-64](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | Which traditional Italian dessert is made by gently thickening sweet wine and egg yolks while whisking? |
| [food-hard-3](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What does 'terroir' refer to? |
| [food-hard-7](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What does 'AOC' or 'AOP' certification indicate in France? |
| [food-hard-13](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What does 'lactic fermentation' produce in vegetables? |
| [food-hard-20](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What is 'mother' in vinegar production? |
| [food-hard-28](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What is 'lees' in winemaking? |
| [food-hard-40](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What is dextrinization? |
| [food-hard-51](../src/server/Questions/FoodDrink.luau) | FoodDrink | substance | What type of beer is a traditional Berliner Weisse? |
| [football-hard-47](../src/server/Questions/Football.luau) | Football | gambling | Who did the Washington Redskins take at No. 6 in the 2007 NFL draft? |
| [geography-easy-9](../src/server/Questions/Geography.luau) | Geography | volatile | Which country has the most people? |
| [geography-medium-42](../src/server/Questions/Geography.luau) | Geography | volatile | Which African country has the largest population? |
| [history-easy-19](../src/server/Questions/History.luau) | History | violence | Which two cities were struck by atomic bombs in 1945? |
| [history-easy-27](../src/server/Questions/History.luau) | History | volatile | Who was the longest-reigning British monarch? |
| [history-easy-41](../src/server/Questions/History.luau) | History | violence | See original source; sensitive historical/fictional event context. |
| [history-easy-61](../src/server/Questions/History.luau) | History | mature | Which U.S. constitutional amendment prohibited denying citizens the vote based on sex? |
| [history-easy-62](../src/server/Questions/History.luau) | History | violence | See original source; sensitive historical/fictional event context. |
| [history-easy-v6-97](../src/server/Questions/History.luau) | History | substance | Which movement sought to stop the manufacture and sale of alcoholic beverages in the United States? |
| [history-medium-4](../src/server/Questions/History.luau) | History | violence | The Black Death swept Europe in which century? |
| [history-medium-10](../src/server/Questions/History.luau) | History | violence | Who was assassinated in Sarajevo in 1914? |
| [history-medium-27](../src/server/Questions/History.luau) | History | substance | What was Prohibition in the United States? |
| [history-medium-38](../src/server/Questions/History.luau) | History | substance | The nineteenth-century Opium Wars were fought primarily between Britain and which empire? |
| [history-medium-44](../src/server/Questions/History.luau) | History | violence | Which pandemic killed tens of millions just after the First World War? |
| [history-medium-53](../src/server/Questions/History.luau) | History | violence | Which medieval English revolt of 1381 involved the killing of Archbishop Simon Sudbury? |
| [history-medium-54](../src/server/Questions/History.luau) | History | substance | Which agreement ended the First Opium War between Britain and Qing China? |
| [history-hard-9](../src/server/Questions/History.luau) | History | violence | See original source; sensitive historical/fictional event context. |
| [history-hard-56](../src/server/Questions/History.luau) | History | violence | Who read the Irish Republic proclamation in 1916 and was executed after the Easter Rising? |
| [technology-easy-v5-38](../src/server/Questions/InventionsTechnology.luau) | InventionsTechnology | volatile | What is a copy of the information currently shown on your screen called? |
| [technology-hard-v5-1](../src/server/Questions/InventionsTechnology.luau) | InventionsTechnology | violence | What architecture lets a processor execute more than one instruction per clock cycle using multiple execution units? |
| [movies-easy-31](../src/server/Questions/Movies.luau) | Movies | fear | What kind of being is E.T. in E.T. the Extra-Terrestrial? |
| [movies-easy-34](../src/server/Questions/Movies.luau) | Movies | fear | What do the heroes of Ghostbusters investigate and capture? |
| [movies-easy-36](../src/server/Questions/Movies.luau) | Movies | violence | Which superhero carries a circular shield marked with a star? |
| [movies-easy-v7-52](../src/server/Questions/Movies.luau) | Movies | violence | Which type of insect is an important clue in The Silence of the Lambs? |
| [movies-easy-v7-57](../src/server/Questions/Movies.luau) | Movies | violence | What are the three main gunfighters searching for in The Good, the Bad and the Ugly? |
| [movies-easy-v6-88](../src/server/Questions/Movies.luau) | Movies | fear | What is the profession of the central characters in the original Ghostbusters? |
| [movies-easy-v6-99](../src/server/Questions/Movies.luau) | Movies | fear | What does the board game in the original Jumanji release into the world? |
| [movies-medium-17](../src/server/Questions/Movies.luau) | Movies | gambling | Which 1972 film centers on the Corleone family? |
| [movies-medium-v7-21](../src/server/Questions/Movies.luau) | Movies | violence | What is a 'blockbuster'? |
| [movies-medium-31](../src/server/Questions/Movies.luau) | Movies | violence | Where does most of 12 Angry Men take place? |
| [movies-medium-v6-58](../src/server/Questions/Movies.luau) | Movies | fear | Which 2005 horror sequel takes place mainly inside a house whose occupants are breathing a lethal gas? |
| [movies-medium-60](../src/server/Questions/Movies.luau) | Movies | violence | Who directed the film “Licence to Kill”? |
| [movies-medium-v6-61](../src/server/Questions/Movies.luau) | Movies | violence | In 12 Angry Men, what is the group assembled to decide? |
| [movies-medium-v6-62](../src/server/Questions/Movies.luau) | Movies | gambling | Which film opens at a mob boss’s daughter’s wedding, where guests come to him for favors? |
| [movies-medium-v6-68](../src/server/Questions/Movies.luau) | Movies | violence | Which character has six fingers and killed Inigo Montoya’s father in The Princess Bride? |
| [movies-medium-v6-84](../src/server/Questions/Movies.luau) | Movies | violence | Which film follows a man trying to identify the murderer of his wife despite an inability to make new memories? |
| [movies-medium-91](../src/server/Questions/Movies.luau) | Movies | fear | Which 2012 stop-motion film follows a boy who can see ghosts? |
| [movies-medium-95](../src/server/Questions/Movies.luau) | Movies | gambling | Which film did Martin Campbell direct? |
| [movies-hard-11](../src/server/Questions/Movies.luau) | Movies | violence | What is 'day for night' shooting? |
| [movies-hard-30](../src/server/Questions/Movies.luau) | Movies | violence | What is 'anamorphic' lensing? |
| [movies-hard-33](../src/server/Questions/Movies.luau) | Movies | violence | What is chiaroscuro lighting? |
| [movies-hard-35](../src/server/Questions/Movies.luau) | Movies | violence | Which technique became strongly associated with the French New Wave? |
| [movies-hard-40](../src/server/Questions/Movies.luau) | Movies | mature | What does 'pre-Code Hollywood' refer to? |
| [movies-hard-v6-71](../src/server/Questions/Movies.luau) | Movies | violence | What happens during a dolly zoom in films such as Vertigo? |
| [music-easy-55](../src/server/Questions/Music.luau) | Music | violence | Which artist is credited as a performer on “Kill 'Em All”? |
| [music-easy-69](../src/server/Questions/Music.luau) | Music | violence | Which artist is credited as a performer on “Appetite for Destruction”? |
| [music-easy-86](../src/server/Questions/Music.luau) | Music | violence | Who released the 2011 album “Up All Night”? |
| [music-medium-73](../src/server/Questions/Music.luau) | Music | fear | Which release features The Cranberries as a credited performer? |
| [music-medium-80](../src/server/Questions/Music.luau) | Music | violence | Which release features Ed Sheeran as a credited performer? |
| [music-medium-90](../src/server/Questions/Music.luau) | Music | fear | Which composer wrote music for “Zombie (The Cranberries song)”? |
| [mythology-easy-1](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Who is the king of the gods in Greek mythology? |
| [mythology-easy-26](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Where do slain Norse warriors feast in the afterlife? |
| [mythology-easy-32](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | What happened when the Hydra lost a head? |
| [mythology-easy-v6-73](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Which outlaw is said to shoot an apple from his son’s head in a Swiss legend? |
| [mythology-easy-v7-74](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | What kind of bird lays golden eggs in a well-known fable? |
| [mythology-medium-2](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Which Greek god was the blacksmith of Olympus? |
| [mythology-medium-5](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | substance | Which Greek god is associated with wine? |
| [mythology-medium-10](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Which hero killed the Minotaur? |
| [mythology-medium-11](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Which hero beheaded Medusa? |
| [mythology-medium-21](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | What role do the Valkyries play? |
| [mythology-medium-22](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Which Egyptian god was killed and restored to rule the dead? |
| [mythology-medium-31](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | fear | What is the Kraken in Scandinavian legend? |
| [mythology-medium-v6-54](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | In the Norse tale of Baldr’s death, which plant is used to kill him? |
| [mythology-medium-v6-60](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | Which god is Osiris’s brother and adversary in the Egyptian story of his death? |
| [mythology-medium-77](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | substance | What domain is associated with Gad (deity)? |
| [mythology-hard-v7-6](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | violence | In Norse myth, which being gives her name to the realm where Baldr goes after his death? |
| [mythology-hard-8](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | fear | Which Greek goddess is associated with witchcraft and crossroads? |
| [mythology-hard-72](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | substance | What concept is a domain of Siris (goddess) in myth? |
| [mythology-hard-74](../src/server/Questions/MythologyLegends.luau) | MythologyLegends | substance | What concept is a domain of Hiʻiaka in myth? |
| [science-medium-20](../src/server/Questions/Science.luau) | Science | mature | What process do cells use to divide for growth and repair? |
| [soccer-easy-23](../src/server/Questions/Soccer.luau) | Soccer | violence | What resolves a knockout match still level after extra time? |
| [soccer-easy-37](../src/server/Questions/Soccer.luau) | Soccer | violence | What is a header? |
| [soccer-hard-11](../src/server/Questions/Soccer.luau) | Soccer | violence | What is the 'away goals rule' historically used for? |
| [soccer-hard-14](../src/server/Questions/Soccer.luau) | Soccer | violence | What is a 'panenka' penalty? |
| [soccer-hard-21](../src/server/Questions/Soccer.luau) | Soccer | violence | What is an 'inverted winger'? |
| [soccer-hard-25](../src/server/Questions/Soccer.luau) | Soccer | violence | What is aggregate score used for? |
| [soccer-hard-38](../src/server/Questions/Soccer.luau) | Soccer | violence | What is a rondo in training? |
| [soccer-hard-v6-73](../src/server/Questions/Soccer.luau) | Soccer | violence | If a penalty kick directly rebounds off the post to its taker, what prevents that player from immediately shooting again? |
| [tv-easy-27](../src/server/Questions/TV.luau) | TV | fear | What do characters commonly call the zombies in The Walking Dead? |
| [tv-medium-6](../src/server/Questions/TV.luau) | TV | violence | Whose death drives the central mystery at the beginning of Twin Peaks? |
| [tv-medium-26](../src/server/Questions/TV.luau) | TV | violence | What is the name of the apartment building in Only Murders in the Building? |
| [tv-medium-56](../src/server/Questions/TV.luau) | TV | mature | Which TV series did Adam Horowitz help create? |
| [tv-medium-74](../src/server/Questions/TV.luau) | TV | violence | Which series features Steve Martin in its cast? |
| [tv-medium-89](../src/server/Questions/TV.luau) | TV | violence | Which series features Ross Bagley in its cast? |
| [tv-medium-v6-92](../src/server/Questions/TV.luau) | TV | mature | Which series follows an Irish family and their friends attending Catholic school during the Troubles? |
| [tv-medium-v6-96](../src/server/Questions/TV.luau) | TV | fear | Which comedy presents four people in an afterlife with a supposed architect called Michael? |
| [tv-hard-35](../src/server/Questions/TV.luau) | TV | violence | See original source; sensitive historical/fictional event context. |
| [tv-hard-38](../src/server/Questions/TV.luau) | TV | violence | What is Moya in Farscape? |
| [tv-hard-40](../src/server/Questions/TV.luau) | TV | fear | What is the title of Buffy the Vampire Slayer's musical episode? |
| [tv-hard-v6-61](../src/server/Questions/TV.luau) | TV | violence | Which character takes a job as a newspaper editor in Los Angeles after The Mary Tyler Moore Show? |
| [videoGames-easy-8](../src/server/Questions/VideoGames.luau) | VideoGames | fear | Which arcade character eats dots while avoiding ghosts? |
| [videoGames-easy-13](../src/server/Questions/VideoGames.luau) | VideoGames | violence | Which arcade game has players shoot descending aliens? |
| [videoGames-easy-31](../src/server/Questions/VideoGames.luau) | VideoGames | fear | What color are the ghosts chasing Pac-Man when he can eat them? |
| [videoGames-easy-36](../src/server/Questions/VideoGames.luau) | VideoGames | violence | Which fighting series is known for the phrase Finish Him? |
| [videoGames-easy-45](../src/server/Questions/VideoGames.luau) | VideoGames | fear | Which Nintendo series has Luigi vacuuming ghosts in a haunted house? |
| [videoGames-easy-v6-68](../src/server/Questions/VideoGames.luau) | VideoGames | volatile | In The Sims, what does the floating diamond over the selected Sim indicate? |
| [videoGames-easy-v7-90](../src/server/Questions/VideoGames.luau) | VideoGames | violence | Which tool is especially associated with Gordon Freeman in the Half-Life series? |
| [videoGames-easy-v7-95](../src/server/Questions/VideoGames.luau) | VideoGames | violence | What does the MERCY command let players do in Undertale once an enemy can be spared? |
| [videoGames-medium-1](../src/server/Questions/VideoGames.luau) | VideoGames | violence | Which studio developed the Portal series? |
| [videoGames-medium-4](../src/server/Questions/VideoGames.luau) | VideoGames | violence | See original source; sensitive historical/fictional event context. |
| [videoGames-medium-9](../src/server/Questions/VideoGames.luau) | VideoGames | fear | Which survival horror series features the Umbrella Corporation? |
| [videoGames-medium-20](../src/server/Questions/VideoGames.luau) | VideoGames | violence | Which western game series is set in the dying days of the frontier? |
| [videoGames-medium-31](../src/server/Questions/VideoGames.luau) | VideoGames | fear | Which horror series is set in a fog-covered American town? |
| [videoGames-medium-63](../src/server/Questions/VideoGames.luau) | VideoGames | violence | See original source; sensitive historical/fictional event context. |
| [videoGames-medium-v6-66](../src/server/Questions/VideoGames.luau) | VideoGames | violence | In Final Fantasy VII, what do characters equip to gain spells and abilities? |
| [videoGames-medium-81](../src/server/Questions/VideoGames.luau) | VideoGames | violence | See original source; sensitive historical/fictional event context. |
| [videoGames-hard-v9-44](../src/server/Questions/VideoGames.luau) | VideoGames | violence | See original source; sensitive historical/fictional event context. |
| [videoGames-hard-63](../src/server/Questions/VideoGames.luau) | VideoGames | violence | See original source; sensitive historical/fictional event context. |
| [videoGames-hard-64](../src/server/Questions/VideoGames.luau) | VideoGames | violence | Which game credits Gunpei Yokoi as a designer? |
| [videoGames-hard-67](../src/server/Questions/VideoGames.luau) | VideoGames | violence | See original source; sensitive historical/fictional event context. |
| [wordplay-medium-v8-40](../src/server/Questions/WordplayLanguage.luau) | WordplayLanguage | substance | What food gives “companion” its distant Latin root? |
| [wordplay-hard-v8-53](../src/server/Questions/WordplayLanguage.luau) | WordplayLanguage | violence | What older action gave us the original narrow sense of “decimate”? |
| [wordplay-hard-v7-63](../src/server/Questions/WordplayLanguage.luau) | WordplayLanguage | substance | Which line contains every letter of the English alphabet exactly once when punctuation and spaces are ignored? |

## Proposed disposition guidance

- Fix ambiguity only after approval; retain original IDs if an approved correction does not change the underlying question identity.
- For adult-topic flags distinguish factual education, fictional references, use/depic­tion and promotion; review the whole row. Do not assume educational history requires removal.
- Add a date/source when a mutable ranking or record is actually being tested; recheck before changing it.
- Check official source evidence for factual concerns before editing. Owner approval is required for existing questions.
