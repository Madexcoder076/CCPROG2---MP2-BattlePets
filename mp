/**
 * Description      : BattlePets - a text-based game that simulates a match between
 *                    a roster of BattlePets between two players.
 * Author/s         : Delos Santos, Diego
 *                    Cabalquinto, Sebastien Miguel
 * Section          : S20C
 * Last Modified    : 30/11/2026
 */

#include <stdio.h>
#include <string.h>

#define RED "\x1b[31m" // Text Color changer
#define RESET "\x1b[0m"
#define MAX_NAME 36
#define MAX_DESC 240
#define MAX_PETS 60
#define MAX_PLAYERS 50
#define ROSTER_SIZE 3
#define NUM_ELEMENTS 8
#define MAX_ELEMENT 10
#define NO_WIN 0
#define MAJORITY_WIN 1
#define LUCKY_WIN 2
#define PLAYERS_FILE "players.txt"
#define PETS_FILE "competdium.txt"
#define MAX_FILENAME 64

/**
 * Represents a single BattlePet in the ComPetDium
 */
struct BattlePet
{
    char name[MAX_NAME + 1];   // Name of the BattlePet (up to 36 chars, no spaces)
    char element[MAX_ELEMENT];          // Elemental affinity (e.g., "Fire", "Water")
    char desc[MAX_DESC + 1];   // Short description (up to 240 chars)
    int matchCount;            // Number of matches the BattlePet has appeared in
};

/**
 * Represents a player of the game
 */
struct Player
{
    char name[MAX_NAME + 1];   // Username (up to 36 chars, no spaces)
    int wins;                  // Number of matches won
    int losses;                // Number of matches lost
    int draws;                 // Number of matches drawn
};

/**
 * Discards everything left in the input buffer up to the newline.
 * @pre none
 */
void clearBuffer()
{
    char c;
    int r;

    r = scanf("%c", &c);
    while (r == 1 && c != '\n')
        r = scanf("%c", &c);
}

/**
 * Reads one line (with spaces) from the keyboard. Leading whitespace is skipped,
 * at most limit characters are stored, and the rest of the line is discarded.
 * The newline is consumed, so clearBuffer() must NOT be called after this.
 * @param str Array that will hold the line
 * @param limit Maximum number of characters to store
 * @pre str can hold limit + 1 characters
 */
void readLine(char str[], int limit)
{
    char ch;
    int len = 0;
    int r;

    r = scanf("%c", &ch);
    while (r == 1 && (ch == ' ' || ch == '\t' || ch == '\n'))
        r = scanf("%c", &ch);

    while (r == 1 && ch != '\n')
    {
        if (len < limit)
        {
            str[len] = ch;
            len++;
        }
        r = scanf("%c", &ch);
    }
    str[len] = '\0';
}

/**
 * Reads one line (with spaces) from a text file. Leading whitespace is skipped,
 * at most limit characters are stored, and the rest of the line is discarded.
 * @param fp File pointer of a file opened for reading
 * @param str Array that will hold the line
 * @param limit Maximum number of characters to store
 * @pre fp is open for reading, str can hold limit + 1 characters
 */
void readFileLine(FILE *fp, char str[], int limit)
{
    char ch;
    int len = 0;
    int r;

    r = fscanf(fp, "%c", &ch);
    while (r == 1 && (ch == ' ' || ch == '\t' || ch == '\n'))
        r = fscanf(fp, "%c", &ch);

    while (r == 1 && ch != '\n')
    {
        if (len < limit)
        {
            str[len] = ch;
            len++;
        }
        r = fscanf(fp, "%c", &ch);
    }
    str[len] = '\0';
}

/**
 * Converts a non-negative integer to its string form (e.g., 12 becomes "12").
 * @param n The number to convert
 * @param str Array that will hold the digits
 * @pre n is not negative, str can hold at least 12 characters
 */
void intToString(int n, char str[])
{
    char digits[12];
    int len = 0;
    int i;

    if (n == 0)
    {
        digits[0] = '0';
        len = 1;
    }
    while (n > 0)
    {
        digits[len] = '0' + n % 10;
        len++;
        n = n / 10;
    }

    for (i = 0; i < len; i++)
        str[i] = digits[len - 1 - i];
    str[len] = '\0';
}

/**
 * Builds the path src/saved_roster/<player name>.txt.
 * @param filename Array that will hold the path
 * @param playerName Name of the player
 * @pre filename can hold MAX_FILENAME characters, playerName is a valid username
 */
void makeRosterPath(char filename[], char playerName[])
{
    strcpy(filename, "src/saved_roster/");
    strcat(filename, playerName);
    strcat(filename, ".txt");
}

/**
 * Builds the path src/results/match_<n>.txt.
 * @param filename Array that will hold the path
 * @param n The match number
 * @pre filename can hold MAX_FILENAME characters, n is not negative
 */
void makeResultPath(char filename[], int n)
{
    char number[12];

    intToString(n, number);
    strcpy(filename, "src/results/match_");
    strcat(filename, number);
    strcat(filename, ".txt");
}

/**
 * Prints blank lines to push the previous screen out of view,
 * so the other player cannot see a roster.
 * @pre none
 */
void hideScreen()
{
    int i;

    for (i = 0; i < 50; i++)
        printf("\n");
}

/**
 * Asks a yes/no question until y or n is entered.
 * @param question The question to ask (without the "(y/n)" part)
 * @return 1 if the answer is yes, 0 if it is no
 * @pre question is a null-terminated string
 */
int askYesNo(char question[])
{
    char cAnswer = ' ';

    while (cAnswer != 'y' && cAnswer != 'Y' && cAnswer != 'n' && cAnswer != 'N')
    {
        printf("%s (y/n): ", question);
        scanf(" %c", &cAnswer);
        clearBuffer();

        if (cAnswer != 'y' && cAnswer != 'Y' && cAnswer != 'n' && cAnswer != 'N')
            printf(RED "Please enter y or n." RESET "\n");
    }

    return cAnswer == 'y' || cAnswer == 'Y';
}

/**
 * Checks if a file exists (can be opened for reading).
 * @param filename Name of the file to check
 * @return 1 if the file exists, 0 otherwise
 * @pre filename is a null-terminated string
 */
int fileExists(char filename[])
{
    FILE *fp;
    int exists = 0;

    fp = fopen(filename, "r");
    if (fp != NULL)
    {
        fclose(fp);
        exists = 1;
    }

    return exists;
}

/**
 * Finds a BattlePet by name.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @param name The name to look for
 * @return Index of the BattlePet, or -1 if there is none with that name
 * @pre nPets is between 0 and MAX_PETS
 */
int findPet(struct BattlePet pets[], int nPets, char name[])
{
    int i = 0;
    int index = -1;

    while (index == -1 && i < nPets)
    {
        if (strcmp(pets[i].name, name) == 0)
            index = i;
        i++;
    }

    return index;
}

/**
 * Loads the players from players.txt.
 * @param players Array that will hold the players
 * @return The number of players loaded (0 if the file does not exist yet)
 * @pre players can hold MAX_PLAYERS players
 */
int loadPlayers(struct Player players[])
{
    FILE *fp;
    int count = 0;

    fp = fopen(PLAYERS_FILE, "r");
    if (fp != NULL)
    {
        /* 36 = MAX_NAME. Whitespace in the format skips the newlines. */
        while (count < MAX_PLAYERS &&
               fscanf(fp, "%36s %d %d %d", players[count].name, &players[count].wins,
                      &players[count].losses, &players[count].draws) == 4)
            count++;
        fclose(fp);
    }

    return count;
}

/**
 * Saves all players to players.txt (replaces the old contents).
 * @param players Array of players
 * @param nPlayers Number of players in the array
 * @pre nPlayers is between 0 and MAX_PLAYERS
 */
void savePlayers(struct Player players[], int nPlayers)
{
    FILE *fp;
    int i;

    fp = fopen(PLAYERS_FILE, "w");
    if (fp == NULL)
        printf(RED "Could not save %s!" RESET "\n", PLAYERS_FILE);
    else
    {
        for (i = 0; i < nPlayers; i++)
            fprintf(fp, "%s\n%d\n%d\n%d\n\n", players[i].name, players[i].wins,
                    players[i].losses, players[i].draws);
        fclose(fp);
    }
}

/**
 * Loads the BattlePets from competdium.txt.
 * @param pets Array that will hold the BattlePets
 * @return The number of BattlePets loaded, or -1 if the file does not exist
 * @pre pets can hold MAX_PETS BattlePets
 */
int loadPets(struct BattlePet pets[])
{
    FILE *fp;
    int count = -1;
    int ok = 1;

    fp = fopen(PETS_FILE, "r");
    if (fp != NULL)
    {
        count = 0;
        /* 36 = MAX_NAME, 9 = MAX_ELEMENT - 1 */
        while (ok && count < MAX_PETS)
        {
            if (fscanf(fp, "%36s %9s", pets[count].name, pets[count].element) == 2)
            {
                readFileLine(fp, pets[count].desc, MAX_DESC);
                if (fscanf(fp, "%d", &pets[count].matchCount) == 1)
                    count++;
                else
                    ok = 0;
            }
            else
                ok = 0;
        }
        fclose(fp);
    }

    return count;
}

/**
 * Saves all BattlePets to competdium.txt (replaces the old contents).
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @pre nPets is between 0 and MAX_PETS
 */
void savePets(struct BattlePet pets[], int nPets)
{
    FILE *fp;
    int i;

    fp = fopen(PETS_FILE, "w");
    if (fp == NULL)
        printf(RED "Could not save %s!" RESET "\n", PETS_FILE);
    else
    {
        for (i = 0; i < nPets; i++)
            fprintf(fp, "%s\n%s\n%s\n%d\n\n", pets[i].name, pets[i].element,
                    pets[i].desc, pets[i].matchCount);
        fclose(fp);
    }
}

/**
 * Saves a roster to saved_roster/<player name>.txt (replaces any old one).
 * @param pets Array of BattlePets in the ComPetDium
 * @param roster 3x3 grid of BattlePet indices
 * @param playerName Name of the player who owns the roster
 * @return 1 if the roster was saved, 0 if the file could not be written
 * @pre roster contains valid indices into pets
 */
int saveRoster(struct BattlePet pets[], int roster[ROSTER_SIZE][ROSTER_SIZE], char playerName[])
{
    char filename[MAX_FILENAME];
    FILE *fp;
    int row, col;
    int saved = 0;

    makeRosterPath(filename, playerName);
    fp = fopen(filename, "w");
    if (fp != NULL)
    {
        for (row = 0; row < ROSTER_SIZE; row++)
            for (col = 0; col < ROSTER_SIZE; col++)
                fprintf(fp, "%s\n", pets[roster[row][col]].name);
        fclose(fp);
        saved = 1;
    }

    return saved;
}

/**
 * Loads a player's saved roster from saved_roster/<player name>.txt.
 * The roster is rejected if the file is missing, incomplete, has a duplicate,
 * or has a BattlePet that is no longer in the ComPetDium.
 * @param pets Array of BattlePets in the ComPetDium
 * @param nPets Number of BattlePets in the array
 * @param roster 3x3 grid that will hold the BattlePet indices
 * @param playerName Name of the player who owns the roster
 * @return 1 if the roster was loaded, 0 otherwise
 * @pre nPets is between 0 and MAX_PETS
 */
int loadRoster(struct BattlePet pets[], int nPets, int roster[ROSTER_SIZE][ROSTER_SIZE],
               char playerName[])
{
    char filename[MAX_FILENAME];
    char name[MAX_NAME + 2];
    int used[MAX_PETS] = {0};
    FILE *fp;
    int row, col;
    int index;
    int valid = 1;

    makeRosterPath(filename, playerName);
    fp = fopen(filename, "r");
    if (fp == NULL)
    {
        valid = 0;
        printf(RED "No saved roster found for %s." RESET "\n", playerName);
    }
    else
    {
        for (row = 0; valid && row < ROSTER_SIZE; row++)
        {
            for (col = 0; valid && col < ROSTER_SIZE; col++)
            {
                if (fscanf(fp, "%36s", name) != 1)
                    valid = 0;
                else
                {
                    index = findPet(pets, nPets, name);
                    if (index == -1 || used[index])
                        valid = 0;
                    else
                    {
                        roster[row][col] = index;
                        used[index] = 1;
                    }
                }
            }
        }
        fclose(fp);

        if (valid)
            printf("Loaded %s\n", filename);
        else
            printf(RED "The saved roster is invalid or has BattlePets that no longer exist." RESET "\n");
    }

    return valid;
}

/**
 * Finds the number for the next match result file by checking which
 * results/match_<n>.txt files already exist. This never resets between runs.
 * @return The next unused match number (starting at 1)
 * @pre none
 */
int getNextMatchNumber()
{
    char filename[MAX_FILENAME];
    int n = 1;

    makeResultPath(filename, n);
    while (fileExists(filename))
    {
        n++;
        makeResultPath(filename, n);
    }

    return n;
}

/**
 * Checks if a BattlePet name is valid: 1-36 characters, only letters and '-'.
 * @param name The name to check
 * @return 1 if valid, 0 otherwise
 * @pre name is a null-terminated string
 */
int isValidName(char name[])
{
    int i = 0;
    int valid = 1;
    int len = strlen(name);

    if (len == 0 || len > MAX_NAME)
        valid = 0;

    while (valid && i < len)
    {
        if (!((name[i] >= 'A' && name[i] <= 'Z') ||
              (name[i] >= 'a' && name[i] <= 'z') ||
              name[i] == '-'))
            valid = 0;
        i++;
    }

    return valid;
}

/**
 * Checks if a BattlePet with the given name is already in the ComPetDium.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @param name The name to look for
 * @param skip Index of a BattlePet to ignore (-1 to check every BattlePet)
 * @return 1 if the name already exists, 0 otherwise
 * @pre nPets is between 0 and MAX_PETS
 */
int nameExists(struct BattlePet pets[], int nPets, char name[], int skip)
{
    int i = 0;
    int found = 0;

    while (!found && i < nPets)
    {
        if (i != skip && strcmp(pets[i].name, name) == 0)
            found = 1;
        i++;
    }

    return found;
}

/**
 * Fills an array with the names of the 8 elements, in the same order as the
 * rows and columns of the elemental affinity matrix (Appendix C).
 * @param elements Array that will hold the element names
 * @pre none
 */
void loadElements(char elements[NUM_ELEMENTS][MAX_ELEMENT])
{
    strcpy(elements[0], "Fire");
    strcpy(elements[1], "Water");
    strcpy(elements[2], "Grass");
    strcpy(elements[3], "Earth");
    strcpy(elements[4], "Air");
    strcpy(elements[5], "Electric");
    strcpy(elements[6], "Ice");
    strcpy(elements[7], "Metal");
}

/**
 * Shows the 8 elements and asks the user to pick one.
 * Keeps asking until a valid number is entered.
 * @param element Array that will hold the chosen element's name
 * @pre element can hold at least 10 characters
 */
void chooseElement(char element[])
{
    char elements[NUM_ELEMENTS][MAX_ELEMENT];
    int nChoice = 0;
    int i;

    loadElements(elements);
    while (nChoice < 1 || nChoice > NUM_ELEMENTS)
    {
        printf("Element\n");
        for (i = 0; i < NUM_ELEMENTS; i++)
            printf("  [%d] %s\n", i + 1, elements[i]);
        printf(">> ");

        if (scanf("%d", &nChoice) != 1)
            nChoice = 0;
        clearBuffer();

        if (nChoice < 1 || nChoice > NUM_ELEMENTS)
            printf(RED "Invalid choice! Please try again" RESET "\n");
    }

    strcpy(element, elements[nChoice - 1]);
}

/**
 * Asks for a BattlePet name until a valid and unused one is entered.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @param skip Index of a BattlePet whose name may be reused (-1 if none)
 * @param name Array that will hold the valid name
 * @pre name can hold at least MAX_NAME + 2 characters
 */
void inputName(struct BattlePet pets[], int nPets, int skip, char name[])
{
    int valid = 0;

    do
    {
        printf("\nName (letters and - only, max %d): ", MAX_NAME);
        readLine(name, MAX_NAME + 1);

        if (!isValidName(name))
            printf(RED "Invalid name!" RESET "\n");
        else if (nameExists(pets, nPets, name, skip))
            printf(RED "That name already exists!" RESET "\n");
        else
            valid = 1;
    } while (!valid);
}

/**
 * Asks for a BattlePet description until a valid one is entered.
 * @param desc Array that will hold the valid description
 * @pre desc can hold at least MAX_DESC + 2 characters
 */
void inputDesc(char desc[])
{
    int valid = 0;

    do
    {
        printf("Description (max %d characters): ", MAX_DESC);
        readLine(desc, MAX_DESC + 1);

        if (strlen(desc) > MAX_DESC)
            printf(RED "Invalid description!" RESET "\n");
        else
            valid = 1;
    } while (!valid);
}

/**
 * Adds a new BattlePet to the ComPetDium.
 * @param pets Array of BattlePets
 * @param pNPets Pointer to the number of BattlePets (increased by 1 on success)
 * @pre *pNPets is between 0 and MAX_PETS
 */
void addPet(struct BattlePet pets[], int *pNPets)
{
    char name[MAX_NAME + 2];
    char desc[MAX_DESC + 2];

    if (*pNPets >= MAX_PETS)
        printf(RED "The ComPetDium is full!" RESET "\n");
    else
    {
        inputName(pets, *pNPets, -1, name);
        chooseElement(pets[*pNPets].element);
        inputDesc(desc);

        strcpy(pets[*pNPets].name, name);
        strcpy(pets[*pNPets].desc, desc);
        pets[*pNPets].matchCount = 0;
        (*pNPets)++;

        printf("BattlePet added!\n");
    }
}

/**
 * Fills in the details of one BattlePet.
 * @param pPet Pointer to the BattlePet to fill in
 * @param name Name of the BattlePet
 * @param element Elemental affinity of the BattlePet
 * @param desc Short description of the BattlePet
 * @pre strings fit within the limits of struct BattlePet
 */
void setPet(struct BattlePet *pPet, char name[], char element[], char desc[])
{
    strcpy(pPet->name, name);
    strcpy(pPet->element, element);
    strcpy(pPet->desc, desc);
    pPet->matchCount = 0;
}

/**
 * Loads the 16 initial BattlePets (Appendix D) into the array.
 * @param pets Array that will hold the BattlePets
 * @return The number of BattlePets loaded
 * @pre pets can hold at least 16 BattlePets
 */
int loadDefaultPets(struct BattlePet pets[])
{
    setPet(&pets[0], "Solaraffe", "Fire", "A fiery and majestic giraffe that harnesses the power of the sun.");
    setPet(&pets[1], "Firepupp", "Fire", "A loyal, flame-breathing dog that races through the night with fiery speed.");
    setPet(&pets[2], "Hydrake", "Water", "A sleek, serpentine creature that can summon powerful waves and whip through currents with ease.");
    setPet(&pets[3], "Meowguro", "Water", "A playful, aquatic catfish with feline-like agility in the water.");
    setPet(&pets[4], "Grawl", "Grass", "A wise and stealthy owl, covered in leaves and vines, blending into nature.");
    setPet(&pets[5], "Barkbear", "Grass", "A sturdy bear with a bark-like skin, nearly indestructible in nature's wilds.");
    setPet(&pets[6], "Terrashark", "Earth", "An earth-dwelling predator with the fierce speed and agility of a shark.");
    setPet(&pets[7], "Roarland", "Earth", "A fierce, rock-covered tiger with the ability to cause earth tremors with every roar.");
    setPet(&pets[8], "Airsting", "Air", "A graceful, flying stingray that glides through the air with the elegance of the wind.");
    setPet(&pets[9], "Zephyram", "Air", "A fast-moving ram that uses the power of the wind to leap great distances.");
    setPet(&pets[10], "Zaprat", "Electric", "A rat with fur that crackles with electric energy, using it to stun foes.");
    setPet(&pets[11], "Joltaroo", "Electric", "A kangaroo with electric energy that surges through its powerful legs when it jumps.");
    setPet(&pets[12], "Hailhound", "Ice", "A swift, fierce dog that can summon hailstorms, using the frozen pellets as weapons.");
    setPet(&pets[13], "Crocodice", "Ice", "A massive crocodile whose scales are covered in a thick layer of ice, allowing it to stalk through frozen waters.");
    setPet(&pets[14], "Steelephant", "Metal", "A massive elephant with skin as tough as steel, capable of trampling through anything.");
    setPet(&pets[15], "Rustcoon", "Metal", "A clever raccoon with metallic fur that can withstand rust and corrosion, scavenging through abandoned factories.");

    return 16;
}

/**
 * Displays all BattlePets as a numbered list (name and element only).
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @pre nPets is between 0 and MAX_PETS
 */
void showPetList(struct BattlePet pets[], int nPets)
{
    int i;

    printf("\nComPetDium\n");
    for (i = 0; i < nPets; i++)
        printf("  [%d] %s (%s)\n", i + 1, pets[i].name, pets[i].element);
}

/**
 * Displays a player's roster grid using BattlePet array indices.
 * @param pets Array of BattlePets in the ComPetDium
 * @param roster 3x3 grid containing BattlePet indices or -1 for empty slots
 * @pre roster contains either -1 or a valid index into pets
 */
void displayRoster(struct BattlePet pets[], int roster[ROSTER_SIZE][ROSTER_SIZE])
{
    int row, col;

    printf("\nMatch Roster\n");
    for (row = 0; row < ROSTER_SIZE; row++)
    {
        for (col = 0; col < ROSTER_SIZE; col++)
        {
            if (roster[row][col] == -1)
                printf("< > ");
            else
                printf("<%s> ", pets[roster[row][col]].name);
        }
        printf("\n");
    }
}

/**
 * Creates a 3x3 roster by selecting BattlePets from the ComPetDium.
 * A BattlePet can only be selected once in the current player's roster.
 * @param pets Array of BattlePets in the ComPetDium
 * @param nPets Number of BattlePets available
 * @param roster 3x3 grid to store the selected BattlePet indices
 * @param title Text shown in the prompts (e.g., "Player 1")
 * @pre nPets is at least ROSTER_SIZE * ROSTER_SIZE and at most MAX_PETS
 * @pre roster is a valid 3x3 array
 */
void createRoster(struct BattlePet pets[], int nPets, int roster[ROSTER_SIZE][ROSTER_SIZE], char title[])
{
    int row, col, i, choice, valid;
    int picked[MAX_PETS] = {0};

    for (row = 0; row < ROSTER_SIZE; row++)
        for (col = 0; col < ROSTER_SIZE; col++)
            roster[row][col] = -1;

    printf("\n%s - Create your roster\n", title);
    for (row = 0; row < ROSTER_SIZE; row++)
    {
        for (col = 0; col < ROSTER_SIZE; col++)
        {
            valid = 0;
            while (!valid)
            {
                displayRoster(pets, roster);
                printf("\nComPetDium\n");
                for (i = 0; i < nPets; i++)
                {
                    if (picked[i])
                        printf("  [x] %s\n", pets[i].name);
                    else
                        printf("  [%d] %s\n", i + 1, pets[i].name);
                }
                printf("Choose a BattlePet for position [%d][%d]: ", row, col);

                if (scanf("%d", &choice) != 1)
                    choice = 0;
                clearBuffer();

                if (choice < 1 || choice > nPets)
                    printf(RED "Invalid selection. Enter a number from 1 to %d." RESET "\n", nPets);
                else if (picked[choice - 1])
                    printf(RED "That BattlePet is already in your roster. Choose another." RESET "\n");
                else
                {
                    roster[row][col] = choice - 1;
                    picked[choice - 1] = 1;
                    valid = 1;
                }
            }
        }
    }

    printf("\n%s roster completed!\n", title);
    displayRoster(pets, roster);
}

/**
 * Displays the full details of one BattlePet.
 * @param pet The BattlePet to display
 * @pre none
 */
void showPetDetails(struct BattlePet pet)
{
    printf("\nName       : %s\n", pet.name);
    printf("Element    : %s\n", pet.element);
    printf("Description: %s\n", pet.desc);
    printf("Matches    : %d\n", pet.matchCount);
}

/**
 * Lets the user pick a BattlePet from the list to view its details.
 * Keeps asking until a valid number is entered. 0 goes back.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @pre nPets is between 0 and MAX_PETS
 */
void viewPets(struct BattlePet pets[], int nPets)
{
    int nChoice = -1;

    while (nChoice != 0)
    {
        showPetList(pets, nPets);
        printf("Enter number to view details (0 to go back): ");

        if (scanf("%d", &nChoice) != 1)
            nChoice = -1;
        clearBuffer();

        if (nChoice >= 1 && nChoice <= nPets)
            showPetDetails(pets[nChoice - 1]);
        else if (nChoice != 0)
            printf(RED "Invalid choice! Please try again" RESET "\n");
    }
}

/**
 * Asks for the name of an existing BattlePet. Keeps asking until a BattlePet
 * with that name is found, or the user types 0 to go back.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @param action Word shown in the prompt (e.g., "edit" or "delete")
 * @return Index of the chosen BattlePet, or -1 if the user went back
 * @pre nPets is between 0 and MAX_PETS
 */
int selectPet(struct BattlePet pets[], int nPets, char action[])
{
    char name[MAX_NAME + 2];
    int index = -1;
    int found;
    int done = 0;

    showPetList(pets, nPets);
    while (!done)
    {
        printf("Enter the name of the BattlePet to %s (0 to go back): ", action);
        readLine(name, MAX_NAME + 1);

        if (strcmp(name, "0") == 0)
            done = 1;
        else
        {
            found = findPet(pets, nPets, name);
            if (found == -1)
                printf(RED "BattlePet not found! Please try again." RESET "\n");
            else
            {
                index = found;
                done = 1;
            }
        }
    }

    return index;
}

/**
 * Lets the user pick a BattlePet by name and change its name, element, or description.
 * The match count is not changed.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @pre nPets is between 0 and MAX_PETS
 */
void editPet(struct BattlePet pets[], int nPets)
{
    char name[MAX_NAME + 2];
    char desc[MAX_DESC + 2];
    int nPick;
    int nField = -1;

    nPick = selectPet(pets, nPets, "edit");
    if (nPick != -1)
    {
        while (nField != 0)
        {
            showPetDetails(pets[nPick]);
            printf("\nEdit\n");
            printf("  [1] Name\n");
            printf("  [2] Element\n");
            printf("  [3] Description\n");
            printf("  [0] Done\n");
            printf(">> ");

            if (scanf("%d", &nField) != 1)
                nField = -1;
            clearBuffer();

            if (nField == 1)
            {
                inputName(pets, nPets, nPick, name);
                strcpy(pets[nPick].name, name);
                printf("Name updated!\n");
            }
            else if (nField == 2)
            {
                chooseElement(pets[nPick].element);
                printf("Element updated!\n");
            }
            else if (nField == 3)
            {
                inputDesc(desc);
                strcpy(pets[nPick].desc, desc);
                printf("Description updated!\n");
            }
            else if (nField != 0)
                printf(RED "Invalid choice! Please try again" RESET "\n");
        }
    }
}

/**
 * Lets the user pick a BattlePet by name and delete it after confirming.
 * The BattlePets after it are shifted up to fill the gap.
 * @param pets Array of BattlePets
 * @param pNPets Pointer to the number of BattlePets (decreased by 1 on delete)
 * @pre *pNPets is between 0 and MAX_PETS
 */
void deletePet(struct BattlePet pets[], int *pNPets)
{
    char question[MAX_NAME + 20];
    int nPick;
    int i;

    nPick = selectPet(pets, *pNPets, "delete");
    if (nPick != -1)
    {
        strcpy(question, "Delete ");
            strcat(question, pets[nPick].name);
            strcat(question, "?");
        if (askYesNo(question))
        {
            for (i = nPick; i < *pNPets - 1; i++)
                pets[i] = pets[i + 1];
            (*pNPets)--;
            printf("BattlePet deleted!\n");
        }
        else
            printf("Delete cancelled.\n");
    }
}

/**
 * Checks if a username is valid: 1-36 characters, no spaces.
 * @param name The username to check
 * @return 1 if valid, 0 otherwise
 * @pre name is a null-terminated string
 */
int isValidUsername(char name[])
{
    int i = 0;
    int valid = 1;
    int len = strlen(name);

    if (len == 0 || len > MAX_NAME)
        valid = 0;

    while (valid && i < len)
    {
        if (name[i] == ' ')
            valid = 0;
        i++;
    }

    return valid;
}

/**
 * Checks if a player with the given username already exists.
 * @param players Array of players
 * @param nPlayers Number of players in the array
 * @param name The username to look for
 * @return 1 if the username already exists, 0 otherwise
 * @pre nPlayers is between 0 and MAX_PLAYERS
 */
int playerExists(struct Player players[], int nPlayers, char name[])
{
    int i = 0;
    int found = 0;

    while (!found && i < nPlayers)
    {
        if (strcmp(players[i].name, name) == 0)
            found = 1;
        i++;
    }

    return found;
}

/**
 * Asks for a new username and adds the player with 0 wins, losses, and draws.
 * Keeps asking until the username is valid and not taken.
 * @param players Array of players
 * @param pNPlayers Pointer to the number of players (increased by 1)
 * @return The index of the newly added player
 * @pre *pNPlayers is less than MAX_PLAYERS
 */
int addPlayer(struct Player players[], int *pNPlayers)
{
    char name[MAX_NAME + 2];
    int valid = 0;
    int index;

    do
    {
        printf("New player username (no spaces): ");
        readLine(name, MAX_NAME + 1);

        if (!isValidUsername(name))
            printf(RED "Invalid username! Max %d characters, no spaces." RESET "\n", MAX_NAME);
        else if (playerExists(players, *pNPlayers, name))
            printf(RED "That username is already taken!" RESET "\n");
        else
            valid = 1;
    } while (!valid);

    index = *pNPlayers;
    strcpy(players[index].name, name);
    players[index].wins = 0;
    players[index].losses = 0;
    players[index].draws = 0;
    (*pNPlayers)++;
    savePlayers(players, *pNPlayers);

    return index;
}

/**
 * Lets a player be chosen from the list or created as a new player.
 * Keeps asking until a valid choice is made.
 * @param players Array of players
 * @param pNPlayers Pointer to the number of players
 * @param title Text shown above the list (e.g., "Player 1")
 * @param taken Index of a player that cannot be chosen (-1 if none)
 * @return The index of the chosen player in the players array
 * @pre *pNPlayers is between 0 and MAX_PLAYERS
 */
int choosePlayer(struct Player players[], int *pNPlayers, char title[], int taken)
{
    int nChoice;
    int index = -1;
    int i;

    while (index < 0)
    {
        printf("\n%s\n", title);
        printf("  [1] <New player>\n");
        for (i = 0; i < *pNPlayers; i++)
            printf("  [%d] %s\n", i + 2, players[i].name);
        printf(">> ");

        if (scanf("%d", &nChoice) != 1)
            nChoice = -1;
        clearBuffer();

        if (nChoice == 1)
        {
            if (*pNPlayers >= MAX_PLAYERS)
                printf(RED "The player list is full!" RESET "\n");
            else
                index = addPlayer(players, pNPlayers);
        }
        else if (nChoice >= 2 && nChoice <= *pNPlayers + 1)
        {
            if (nChoice - 2 == taken)
                printf(RED "That player is already Player 1!" RESET "\n");
            else
                index = nChoice - 2;
        }
        else
            printf(RED "Invalid choice! Please try again" RESET "\n");
    }

    return index;
}

/**
 * Finds the position of an element in the elemental affinity matrix.
 * @param element Name of the element (e.g., "Fire")
 * @return Index from 0 to 7, or -1 if the element is not found
 * @pre element is a null-terminated string
 */
int getElementIndex(char element[])
{
    char elements[NUM_ELEMENTS][MAX_ELEMENT];
    int i = 0;
    int index = -1;

    loadElements(elements);
    while (index == -1 && i < NUM_ELEMENTS)
    {
        if (strcmp(elements[i], element) == 0)
            index = i;
        i++;
    }

    return index;
}

/**
 * Determines who wins when two elements fight, using Appendix C.
 * @param element1 Element of Player 1's BattlePet
 * @param element2 Element of Player 2's BattlePet
 * @return 1 if Player 1's BattlePet wins, 2 if Player 2's wins, 0 for a draw
 * @pre both elements are one of the 8 valid elements
 */
int fightResult(char element1[], char element2[])
{
    /* Row = Player 1's element, column = Player 2's element.
       W = row wins, L = row loses, D = draw */
    char matrix[NUM_ELEMENTS][NUM_ELEMENTS] = {
        {'D', 'L', 'W', 'W', 'D', 'D', 'W', 'L'},  /* Fire     */
        {'W', 'D', 'L', 'D', 'D', 'W', 'L', 'W'},  /* Water    */
        {'L', 'W', 'D', 'W', 'L', 'W', 'L', 'D'},  /* Grass    */
        {'L', 'D', 'L', 'D', 'W', 'L', 'D', 'W'},  /* Earth    */
        {'D', 'D', 'W', 'L', 'D', 'W', 'L', 'L'},  /* Air      */
        {'D', 'L', 'L', 'W', 'L', 'D', 'L', 'W'},  /* Electric */
        {'L', 'W', 'W', 'D', 'W', 'W', 'D', 'L'},  /* Ice      */
        {'W', 'L', 'D', 'L', 'W', 'L', 'W', 'D'}   /* Metal    */
    };
    char outcome;
    int result = 0;

    outcome = matrix[getElementIndex(element1)][getElementIndex(element2)];
    if (outcome == 'W')
        result = 1;
    else if (outcome == 'L')
        result = 2;

    return result;
}

/**
 * Fights every BattlePet against the one in the same grid position.
 * @param pets Array of BattlePets in the ComPetDium
 * @param roster1 Player 1's roster (BattlePet indices)
 * @param roster2 Player 2's roster (BattlePet indices)
 * @param results Grid that will hold 1, 2, or 0 (draw) for each matchup
 * @pre both rosters contain valid indices into pets
 */
void computeResults(struct BattlePet pets[], int roster1[ROSTER_SIZE][ROSTER_SIZE],
                    int roster2[ROSTER_SIZE][ROSTER_SIZE], int results[ROSTER_SIZE][ROSTER_SIZE])
{
    int row, col;

    for (row = 0; row < ROSTER_SIZE; row++)
        for (col = 0; col < ROSTER_SIZE; col++)
            results[row][col] = fightResult(pets[roster1[row][col]].element,
                                            pets[roster2[row][col]].element);
}

/**
 * Displays which BattlePets fight each other.
 * @param pets Array of BattlePets in the ComPetDium
 * @param roster1 Player 1's roster (BattlePet indices)
 * @param roster2 Player 2's roster (BattlePet indices)
 * @pre both rosters contain valid indices into pets
 */
void showMatchups(struct BattlePet pets[], int roster1[ROSTER_SIZE][ROSTER_SIZE],
                  int roster2[ROSTER_SIZE][ROSTER_SIZE])
{
    int row, col;

    printf("\nBattlePets, Fight!\n");
    for (row = 0; row < ROSTER_SIZE; row++)
        for (col = 0; col < ROSTER_SIZE; col++)
            printf("  [%d][%d] %s vs. %s\n", row, col,
                   pets[roster1[row][col]].name, pets[roster2[row][col]].name);
}

/**
 * Displays the results grid, using D for a draw.
 * @param results Grid of 1, 2, or 0 (draw)
 * @pre results only contains 0, 1, or 2
 */
void showResults(int results[ROSTER_SIZE][ROSTER_SIZE])
{
    int row, col;

    printf("\nMatch Results\n");
    for (row = 0; row < ROSTER_SIZE; row++)
    {
        printf(" ");
        for (col = 0; col < ROSTER_SIZE; col++)
        {
            if (results[row][col] == 0)
                printf(" [D]");
            else
                printf(" [%d]", results[row][col]);
        }
        printf("\n");
    }
}

/**
 * Counts how many matchups a player won.
 * @param results Grid of 1, 2, or 0 (draw)
 * @param player 1 or 2
 * @return Number of matchups won by the player
 * @pre results only contains 0, 1, or 2
 */
int countWins(int results[ROSTER_SIZE][ROSTER_SIZE], int player)
{
    int row, col;
    int count = 0;

    for (row = 0; row < ROSTER_SIZE; row++)
        for (col = 0; col < ROSTER_SIZE; col++)
            if (results[row][col] == player)
                count++;

    return count;
}

/**
 * Checks if a player's wins form a full row, column, or diagonal.
 * @param results Grid of 1, 2, or 0 (draw)
 * @param player 1 or 2
 * @return 1 if the player has a line of wins, 0 otherwise
 * @pre results only contains 0, 1, or 2
 */
int hasLine(int results[ROSTER_SIZE][ROSTER_SIZE], int player)
{
    int i, j;
    int found = 0;
    int rowFull, colFull;
    int diag1 = 1;
    int diag2 = 1;

    for (i = 0; i < ROSTER_SIZE; i++)
    {
        rowFull = 1;
        colFull = 1;
        for (j = 0; j < ROSTER_SIZE; j++)
        {
            if (results[i][j] != player)
                rowFull = 0;
            if (results[j][i] != player)
                colFull = 0;
        }
        if (rowFull || colFull)
            found = 1;

        if (results[i][i] != player)
            diag1 = 0;
        if (results[i][ROSTER_SIZE - 1 - i] != player)
            diag2 = 0;
    }

    if (diag1 || diag2)
        found = 1;

    return found;
}

/**
 * Decides the winner of a match. A player with a line of wins gets a Lucky Win
 * (if only one player has a line). Otherwise, the player with more wins gets
 * a Majority Win. If neither applies, there is no winner.
 * @param results Grid of 1, 2, or 0 (draw)
 * @param pType Pointer that will hold NO_WIN, MAJORITY_WIN, or LUCKY_WIN
 * @return 1 if Player 1 wins, 2 if Player 2 wins, 0 if there is no winner
 * @pre results only contains 0, 1, or 2
 */
int determineWinner(int results[ROSTER_SIZE][ROSTER_SIZE], int *pType)
{
    int winner = 0;
    int lucky1 = hasLine(results, 1);
    int lucky2 = hasLine(results, 2);
    int wins1 = countWins(results, 1);
    int wins2 = countWins(results, 2);

    *pType = NO_WIN;
    if (lucky1 && !lucky2)
    {
        winner = 1;
        *pType = LUCKY_WIN;
    }
    else if (lucky2 && !lucky1)
    {
        winner = 2;
        *pType = LUCKY_WIN;
    }
    else if (wins1 > wins2)
    {
        winner = 1;
        *pType = MAJORITY_WIN;
    }
    else if (wins2 > wins1)
    {
        winner = 2;
        *pType = MAJORITY_WIN;
    }

    return winner;
}

/**
 * Displays the winner of the match and the type of win.
 * @param players Array of players
 * @param p1 Index of Player 1 in players
 * @param p2 Index of Player 2 in players
 * @param winner 1, 2, or 0 for no winner
 * @param type NO_WIN, MAJORITY_WIN, or LUCKY_WIN
 * @pre p1 and p2 are valid indices into players
 */
void showWinner(struct Player players[], int p1, int p2, int winner, int type)
{
    printf("\n");
    if (winner == 0)
        printf("Winner: None\n");
    else
    {
        if (winner == 1)
            printf("Winner: %s (Player 1)", players[p1].name);
        else
            printf("Winner: %s (Player 2)", players[p2].name);

        if (type == LUCKY_WIN)
            printf(" [Lucky Win]\n");
        else
            printf(" [Majority Win]\n");
    }
}

/**
 * Updates the players' win/loss/draw counts and the BattlePets' match counts.
 * A BattlePet that is in both rosters has its match count increased by 2.
 * @param players Array of players
 * @param p1 Index of Player 1 in players
 * @param p2 Index of Player 2 in players
 * @param pets Array of BattlePets in the ComPetDium
 * @param roster1 Player 1's roster (BattlePet indices)
 * @param roster2 Player 2's roster (BattlePet indices)
 * @param winner 1, 2, or 0 for no winner
 * @pre p1 and p2 are valid indices into players, rosters have valid indices
 */
void updateStats(struct Player players[], int p1, int p2, struct BattlePet pets[],
                 int roster1[ROSTER_SIZE][ROSTER_SIZE], int roster2[ROSTER_SIZE][ROSTER_SIZE],
                 int winner)
{
    int row, col;

    if (winner == 1)
    {
        players[p1].wins++;
        players[p2].losses++;
    }
    else if (winner == 2)
    {
        players[p2].wins++;
        players[p1].losses++;
    }
    else
    {
        players[p1].draws++;
        players[p2].draws++;
    }

    for (row = 0; row < ROSTER_SIZE; row++)
    {
        for (col = 0; col < ROSTER_SIZE; col++)
        {
            pets[roster1[row][col]].matchCount++;
            pets[roster2[row][col]].matchCount++;
        }
    }
}

/**
 * Saves the match to results/match_<number>.txt.
 * @param pets Array of BattlePets in the ComPetDium
 * @param players Array of players
 * @param p1 Index of Player 1 in players
 * @param p2 Index of Player 2 in players
 * @param roster1 Player 1's roster (BattlePet indices)
 * @param roster2 Player 2's roster (BattlePet indices)
 * @param results Grid of 1, 2, or 0 (draw)
 * @param winner 1, 2, or 0 for no winner
 * @param type NO_WIN, MAJORITY_WIN, or LUCKY_WIN
 * @pre p1 and p2 are valid indices into players, rosters have valid indices
 */
void saveMatchResult(struct BattlePet pets[], struct Player players[], int p1, int p2,
                     int roster1[ROSTER_SIZE][ROSTER_SIZE], int roster2[ROSTER_SIZE][ROSTER_SIZE],
                     int results[ROSTER_SIZE][ROSTER_SIZE], int winner, int type)
{
    char filename[MAX_FILENAME];
    FILE *fp;
    int row, col;

    makeResultPath(filename, getNextMatchNumber());
    fp = fopen(filename, "w");
    if (fp == NULL)
        printf(RED "Could not save the match result! Make sure the results folder exists." RESET "\n");
    else
    {
        fprintf(fp, "Player1: %s\n", players[p1].name);
        fprintf(fp, "Player2: %s\n", players[p2].name);
        fprintf(fp, "\n");
        fprintf(fp, "P1 Roster vs. P2 Roster\n");
        for (row = 0; row < ROSTER_SIZE; row++)
            for (col = 0; col < ROSTER_SIZE; col++)
                fprintf(fp, "%s vs. %s\n", pets[roster1[row][col]].name,
                        pets[roster2[row][col]].name);
        fprintf(fp, "\n");

        fprintf(fp, "Match Results\n");
        for (row = 0; row < ROSTER_SIZE; row++)
        {
            for (col = 0; col < ROSTER_SIZE; col++)
            {
                if (col > 0)
                    fprintf(fp, " ");
                if (results[row][col] == 0)
                    fprintf(fp, "D");
                else
                    fprintf(fp, "%d", results[row][col]);
            }
            fprintf(fp, "\n");
        }
        fprintf(fp, "\n");

        if (winner == 0)
            fprintf(fp, "Winner: None\n");
        else if (winner == 1)
            fprintf(fp, "Winner: %s\n", players[p1].name);
        else
            fprintf(fp, "Winner: %s\n", players[p2].name);

        if (type == LUCKY_WIN)
            fprintf(fp, "Type of Win: Lucky Win\n");
        else if (type == MAJORITY_WIN)
            fprintf(fp, "Type of Win: Majority Win\n");
        else
            fprintf(fp, "Type of Win: None\n");

        fclose(fp);
        printf("\nMatch saved to %s\n", filename);
    }
}

/**
 * Plays out one match: fights, shows the results and winner, updates the stats,
 * then saves the match result, players, and BattlePets to their files.
 * @param pets Array of BattlePets in the ComPetDium
 * @param nPets Number of BattlePets in the array
 * @param players Array of players
 * @param nPlayers Number of players in the array
 * @param p1 Index of Player 1 in players
 * @param p2 Index of Player 2 in players
 * @param roster1 Player 1's roster (BattlePet indices)
 * @param roster2 Player 2's roster (BattlePet indices)
 * @pre p1 and p2 are valid indices into players, rosters have valid indices
 */
void playMatch(struct BattlePet pets[], int nPets, struct Player players[], int nPlayers,
               int p1, int p2, int roster1[ROSTER_SIZE][ROSTER_SIZE], int roster2[ROSTER_SIZE][ROSTER_SIZE])
{
    int results[ROSTER_SIZE][ROSTER_SIZE];
    int winner;
    int type;

    computeResults(pets, roster1, roster2, results);
    winner = determineWinner(results, &type);

    printf("\n%s (Player 1) vs. %s (Player 2)\n", players[p1].name, players[p2].name);
    showMatchups(pets, roster1, roster2);
    showResults(results);
    showWinner(players, p1, p2, winner, type);

    updateStats(players, p1, p2, pets, roster1, roster2, winner);

    saveMatchResult(pets, players, p1, p2, roster1, roster2, results, winner, type);
    savePlayers(players, nPlayers);
    savePets(pets, nPets);
}

/**
 * Lets a player create a roster and save it to saved_roster/<player name>.txt.
 * @param pets Array of BattlePets in the ComPetDium
 * @param nPets Number of BattlePets in the array
 * @param players Array of players
 * @param pNPlayers Pointer to the number of players (changes if a new player is made)
 * @pre nPets is between 0 and MAX_PETS, *pNPlayers is between 0 and MAX_PLAYERS
 */
void saveRosterMenu(struct BattlePet pets[], int nPets, struct Player players[], int *pNPlayers)
{
    char filename[MAX_FILENAME];
    char question[MAX_NAME + 50];
    int roster[ROSTER_SIZE][ROSTER_SIZE];
    int p;
    int go = 1;

    if (nPets < ROSTER_SIZE * ROSTER_SIZE)
        printf(RED "Not enough BattlePets to create a roster. At least %d are required." RESET "\n",
               ROSTER_SIZE * ROSTER_SIZE);
    else
    {
        p = choosePlayer(players, pNPlayers, "Save a roster for", -1);

        makeRosterPath(filename, players[p].name);
        if (fileExists(filename))
        {
            strcpy(question, players[p].name);
            strcat(question, " already has a saved roster. Replace it?");
            go = askYesNo(question);
        }

        if (go)
        {
            createRoster(pets, nPets, roster, players[p].name);
            if (saveRoster(pets, roster, players[p].name))
                printf("Roster saved to %s\n", filename);
            else
                printf(RED "Could not save the roster! Make sure the saved_roster folder exists." RESET "\n");
        }
    }
}

/**
 * Lets a player load their saved roster or create a roster for this match.
 * Then waits for Enter and hides the screen so the other player cannot see it.
 * @param pets Array of BattlePets in the ComPetDium
 * @param nPets Number of BattlePets in the array
 * @param roster 3x3 grid that will hold the BattlePet indices
 * @param title Text shown in the prompts (e.g., "Player 1")
 * @param playerName Name of the player who owns the roster
 * @pre nPets is at least ROSTER_SIZE * ROSTER_SIZE and at most MAX_PETS
 */
void chooseRoster(struct BattlePet pets[], int nPets, int roster[ROSTER_SIZE][ROSTER_SIZE],
                  char title[], char playerName[])
{
    int nChoice;
    int done = 0;

    while (!done)
    {
        printf("\n%s Roster\n", title);
        printf("  [1] Load saved roster\n");
        printf("  [2] Create roster for this match\n");
        printf(">> ");

        if (scanf("%d", &nChoice) != 1)
            nChoice = -1;
        clearBuffer();

        if (nChoice == 1)
        {
            done = loadRoster(pets, nPets, roster, playerName);
            if (done)
                displayRoster(pets, roster);
        }
        else if (nChoice == 2)
        {
            createRoster(pets, nPets, roster, title);
            done = 1;
        }
        else
            printf(RED "Invalid choice! Please try again" RESET "\n");
    }

    printf("\nPress Enter to continue...");
    clearBuffer();
    hideScreen();
}

/**
 * ComPetDium submenu. Every change to the BattlePets is saved to competdium.txt.
 * @param pets Array of BattlePets
 * @param pNPets Pointer to the number of BattlePets (changes when one is added or deleted)
 * @param players Array of players (used for saving rosters)
 * @param pNPlayers Pointer to the number of players
 * @pre *pNPets is between 0 and MAX_PETS, *pNPlayers is between 0 and MAX_PLAYERS
 */
void competdiumMenu(struct BattlePet pets[], int *pNPets, struct Player players[], int *pNPlayers)
{
    int nChoice = -1;

    while (nChoice != 0)
    {
        printf("\nComPetDium Menu\n");
        printf("  [1] View BattlePets\n");
        printf("  [2] Add BattlePet\n");
        printf("  [3] Edit BattlePet\n");
        printf("  [4] Delete BattlePet\n");
        printf("  [5] Save Roster\n");
        printf("  [0] Back\n");
        printf(">> ");

        if (scanf("%d", &nChoice) != 1)
            nChoice = -1;
        clearBuffer();

        if (nChoice == 1)
            viewPets(pets, *pNPets);
        else if (nChoice == 2)
        {
            addPet(pets, pNPets);
            savePets(pets, *pNPets);
        }
        else if (nChoice == 3)
        {
            editPet(pets, *pNPets);
            savePets(pets, *pNPets);
        }
        else if (nChoice == 4)
        {
            deletePet(pets, pNPets);
            savePets(pets, *pNPets);
        }
        else if (nChoice == 5)
            saveRosterMenu(pets, *pNPets, players, pNPlayers);
        else if (nChoice != 0)
            printf(RED "Invalid choice! Please try again" RESET "\n");
    }
}

/**
 * Checks if player a ranks higher than player b (more wins; if tied, fewer losses).
 * @param a The first player
 * @param b The second player
 * @return 1 if a ranks higher than b, 0 otherwise
 * @pre none
 */
int isHigherPlayer(struct Player a, struct Player b)
{
    int higher = 0;

    if (a.wins > b.wins)
        higher = 1;
    else if (a.wins == b.wins && a.losses < b.losses)
        higher = 1;

    return higher;
}

/**
 * Fills order with player indices sorted from best to worst (insertion sort).
 * The players array itself is not rearranged.
 * @param players Array of players
 * @param nPlayers Number of players in the array
 * @param order Array that will hold the sorted indices
 * @pre nPlayers is between 0 and MAX_PLAYERS, order can hold nPlayers indices
 */
void sortPlayers(struct Player players[], int nPlayers, int order[])
{
    int i, j, key;

    for (i = 0; i < nPlayers; i++)
        order[i] = i;

    for (i = 1; i < nPlayers; i++)
    {
        key = order[i];
        j = i - 1;
        while (j >= 0 && isHigherPlayer(players[key], players[order[j]]))
        {
            order[j + 1] = order[j];
            j--;
        }
        order[j + 1] = key;
    }
}

/**
 * Fills order with BattlePet indices sorted by most matches (insertion sort).
 * The pets array itself is not rearranged.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @param order Array that will hold the sorted indices
 * @pre nPets is between 0 and MAX_PETS, order can hold nPets indices
 */
void sortPets(struct BattlePet pets[], int nPets, int order[])
{
    int i, j, key;

    for (i = 0; i < nPets; i++)
        order[i] = i;

    for (i = 1; i < nPets; i++)
    {
        key = order[i];
        j = i - 1;
        while (j >= 0 && pets[key].matchCount > pets[order[j]].matchCount)
        {
            order[j + 1] = order[j];
            j--;
        }
        order[j + 1] = key;
    }
}

/**
 * Displays the top 5 players, sorted by most wins.
 * @param players Array of players
 * @param nPlayers Number of players in the array
 * @pre nPlayers is between 0 and MAX_PLAYERS
 */
void showTopPlayers(struct Player players[], int nPlayers)
{
    int order[MAX_PLAYERS];
    int i;

    printf("\nTop 5 Players\n");
    if (nPlayers == 0)
        printf("  No players yet.\n");
    else
    {
        sortPlayers(players, nPlayers, order);
        for (i = 0; i < nPlayers && i < 5; i++)
            printf("  [%d] %s (W:%d, L:%d, D:%d)\n", i + 1, players[order[i]].name,
                   players[order[i]].wins, players[order[i]].losses, players[order[i]].draws);
    }
}

/**
 * Displays the top 5 BattlePets, sorted by number of matches they appeared in.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @pre nPets is between 0 and MAX_PETS
 */
void showTopPets(struct BattlePet pets[], int nPets)
{
    int order[MAX_PETS];
    int i;

    printf("\nTop 5 BattlePets\n");
    if (nPets == 0)
        printf("  No BattlePets yet.\n");
    else
    {
        sortPets(pets, nPets, order);
        for (i = 0; i < nPets && i < 5; i++)
            printf("  [%d] %s (%d matches)\n", i + 1, pets[order[i]].name,
                   pets[order[i]].matchCount);
    }
}

/**
 * View Statistics submenu.
 * @param pets Array of BattlePets
 * @param nPets Number of BattlePets in the array
 * @param players Array of players
 * @param nPlayers Number of players in the array
 * @pre nPets is between 0 and MAX_PETS, nPlayers is between 0 and MAX_PLAYERS
 */
void statisticsMenu(struct BattlePet pets[], int nPets, struct Player players[], int nPlayers)
{
    int nChoice = -1;

    while (nChoice != 0)
    {
        printf("\nStatistics Menu\n");
        printf("  [1] Top 5 Players\n");
        printf("  [2] Top 5 BattlePets\n");
        printf("  [0] Back\n");
        printf(">> ");

        if (scanf("%d", &nChoice) != 1)
            nChoice = -1;
        clearBuffer();

        if (nChoice == 1)
            showTopPlayers(players, nPlayers);
        else if (nChoice == 2)
            showTopPets(pets, nPets);
        else if (nChoice != 0)
            printf(RED "Invalid choice! Please try again" RESET "\n");
    }
}

int main()
{
    struct BattlePet pets[MAX_PETS];     // the ComPetDium
    struct Player players[MAX_PLAYERS];  // all known players
    int nPets;                           // how many BattlePets are in the ComPetDium
    int nPlayers;                    // how many players there are
    int p1;                              // index of Player 1 in players
    int p2;                              // index of Player 2 in players
    int roster1[ROSTER_SIZE][ROSTER_SIZE];
    int roster2[ROSTER_SIZE][ROSTER_SIZE];
    int nChoice = 0;

    nPets = loadPets(pets);
    if (nPets == -1) // competdium.txt does not exist yet, so start with the 16 defaults
    {
        nPets = loadDefaultPets(pets);
        savePets(pets, nPets);
    }
    nPlayers = loadPlayers(players);

    do
    {
        printf("\nMain Menu\n");
        printf("  [1] Battle!\n");
        printf("  [2] ComPetDium\n");
        printf("  [3] View Statistics\n");
        printf("  [0] Exit\n");
        printf(">> ");

        if (scanf("%d", &nChoice) != 1)
            nChoice = -1;
        clearBuffer(); // runs after EVERY read, so input like "3abc" is handled too

        if (nChoice == 1)
        {
            if (nPets < ROSTER_SIZE * ROSTER_SIZE)
                printf(RED "Not enough BattlePets to create a roster. At least %d are required." RESET "\n",
                       ROSTER_SIZE * ROSTER_SIZE);
            else
            {
                p1 = choosePlayer(players, &nPlayers, "Player 1", -1);
                chooseRoster(pets, nPets, roster1, "Player 1", players[p1].name);
                p2 = choosePlayer(players, &nPlayers, "Player 2", p1);
                chooseRoster(pets, nPets, roster2, "Player 2", players[p2].name);
                playMatch(pets, nPets, players, nPlayers, p1, p2, roster1, roster2);
            }
        }
        else if (nChoice == 2)
            competdiumMenu(pets, &nPets, players, &nPlayers);
        else if (nChoice == 3)
            statisticsMenu(pets, nPets, players, nPlayers);
        else if (nChoice == 0)
            printf("Exiting...\n");
        else
            printf(RED "Invalid Choice! Please try again" RESET "\n");

    } while (nChoice != 0);

    return 0;
}


/**
 * This is to certify that this project is my/our own work, based on my/our personal
 * efforts in studying and applying the concepts learned. I/We have constructed the
 * functions and their respective algorithms and corresponding code by myself/ourselves.
 * The program was run, tested, and debugged by my/our own efforts. I/We further certify
 * that I/we have not copied in part or whole or otherwise plagiarized the work of
 * other students and/or persons.
 *
 * Delos Santos, Diego (DLSU ID# <number>)
 * Cabalquinto, Sebastien Miguel (DLSU ID# <12412171)
 */
