/*
* Logic Quest (LQ): Task 3A Path Planner with Decryption
*
* Computes the shortest path on the Logic Quest arena (nodes N1..N36), with the
* line weights of Figure 1 on the Task 3A page: straight line 5, ring arcs
* 7 / 11 / 15 / 19 (inner ring to outermost ring), wavy line N1-N36 100.
*
* Inputs : current_node, next_node, is_encrypted
*   current_node     : where the bot is, 1..36. The path starts here.
*                      At the first location the bot is in the start box, N35.
*   is_encrypted = 0 : next_node is a node number.
*                      Path: current_node -> next_node.
*   is_encrypted = 1 : next_node is the 8-byte encrypted code, encrypted with
*                      PRESENT-80.
*                      Path: current_node -> the drop node in the block.
*
* Decrypted code (8 bytes, byte 0 first):
*   byte 0     : done flag (1 = last block: no pick-up after this drop)
*   byte 1..5  : message, 5 ASCII characters (0x00 = no character)
*   byte 6     : next pick-up node 1..36 (not used when the done flag is 1)
*   byte 7     : drop node 1..36 for this block
*   e.g. message "HELLO", drop at N26, then pick up at N12
*        -> 00 48 45 4C 4C 4F 0C 1A = 0048454C4C4F0C1A
*
* Outputs:
*   is_encrypted = 0 : the path from current_node to next_node.
*   is_encrypted = 1 : the message (message[]) and the path from current_node
*                      to the drop node. When the done flag is 0, the inputs
*                      for the next run are written too:
*                          IS_ENCRYPTED = 0
*                          CURRENT_NODE = the drop node
*                          NEXT_NODE    = the next pick-up node
*                      When the done flag is 1, the inputs are left as they are.
*
* Output (PC), read by test.sh line by line:
*   is_encrypted = 0     is_encrypted = 1, done = 0     is_encrypted = 1, done = 1
*   35                   Message : HELLO                Message : BYE
*   ...                  7                              7
*   7                    ...                            ...
*                        26                             26
*                        Next current_node : 26         Done
*                        Next next_node : 12
*   The path is one node per line, first node first. The message line shows
*   the non-zero message bytes as characters. The code at the end of main
*   prints all of this from message[], path_planned[], idx and the inputs
*   written for the next run.
*
* Debug prints: start every debug line with "dbg:" (see Functions Usage
*   below). test.sh and the evaluator skip the lines that start with "dbg:".
*   Any other extra line counts as part of your output and makes it wrong.
*
* PRESENT-80 (the cipher used for the encrypted codes):
*   block 64 bits, key 80 bits = A1 B2 C3 D4 E5 F6 07 18 29 3A (PRESENT_KEY_* below),
*   31 rounds. See the Task 3A page for the full description of the encryption;
*   your program has to do the reverse.
*
* Data memory ranges (used on the RISC-V CPU, Task 3B):
*   0x02000000 .. 0x0200000F : inputs
*   0x02000010 .. 0x0200001F : outputs (0x0200001C = CPU_DONE)
*   0x02000020 and up        : working memory, stack at the top
*
* Inputs  : ENCRYPTED_HI (0x02000000)  encrypted block, bytes 0..3 (first 8 hex digits)
*           ENCRYPTED_LO (0x02000004)  encrypted block, bytes 4..7 (last 8 hex digits)
*           IS_ENCRYPTED (0x02000008)  0 or 1                            } written for
*           NEXT_NODE    (0x0200000C)  next node, when IS_ENCRYPTED = 0   } the next run
*           CURRENT_NODE (0x0200000D)  current node (where the bot is)    } when done = 0
* Outputs : MESSAGE_0..4 (0x02000010 .. 0x02000014)  message, block bytes 1..5
*           NODE_POINT   (0x02000018)  every node of the path, written in order
*           CPU_DONE     (0x0200001C)  = 1 when finished
*
* Make sure you don't change anything outside the "Add your code here" sections.
*/

#include <stdlib.h>
#include <stdbool.h>
#include <stdint.h>
#include <limits.h>

// PRESENT-80 key: A1 B2 C3 D4 E5 F6 07 18 29 3A
#define PRESENT_KEY_HI  0xA1B2C3D4   // key bits 79..48
#define PRESENT_KEY_MID 0xE5F60718   // key bits 47..16
#define PRESENT_KEY_LO  0x293A       // key bits 15..0

#ifdef __linux__ // for host pc

    #include <stdio.h>

    void _put_byte(char c) { putchar(c); }

    void _put_str(char *str) {
        while (*str) {
            _put_byte(*str++);
        }
    }

    void print_output(uint8_t num) {
        if (num == 0) {
            putchar('0'); // if the number is 0, directly print '0'
            _put_byte('\n');
            return;
        }

        // convert the integer to a string
        char buffer[20];
        uint8_t index = 0;

        while (num > 0) {
            buffer[index++] = '0' + num % 10; // convert the last digit to its character representation
            num /= 10;                        // move to the next digit
        }
        // print the characters in reverse order (from right to left)
        while (index > 0) { putchar(buffer[--index]); }
        _put_byte('\n');
    }

    void _put_value(uint8_t val) { print_output(val); }

    // print a 32-bit value as 8 hex digits and a newline (e.g. the decrypted block)
    void _put_hex(uint32_t val) { printf("%08X\n", (unsigned int)val); }

    // read 16 hex digits into two 32-bit words, returns 0 if the text is not 16 hex digits
    int read_block(const char *hex, uint32_t *hi, uint32_t *lo) {
        uint32_t word[2] = { 0, 0 };
        if (hex[0] == '0' && (hex[1] == 'x' || hex[1] == 'X')) hex += 2;
        for (int n = 0; n < 16; n++) {
            char c = hex[n];
            uint32_t d;
            if      (c >= '0' && c <= '9') d = c - '0';
            else if (c >= 'a' && c <= 'f') d = c - 'a' + 10;
            else if (c >= 'A' && c <= 'F') d = c - 'A' + 10;
            else return 0;
            word[n >> 3] = (word[n >> 3] << 4) | d;
        }
        if (hex[16] != '\0') return 0;
        *hi = word[0];
        *lo = word[1];
        return 1;
    }

    /*
     * On the PC there is no data memory at 0x02000000, so MEM32(address) is a
     * normal array (one entry per 32-bit word). On the CPU it is the real
     * data memory. Either way, MEM32(0x02000020) reads the same place.
     */
    static uint32_t pc_data_mem[128];
    #define MEM32(addr)  (pc_data_mem[((addr) - 0x02000000u) >> 2])

#else  // for the test device

    void _put_byte(char c) { }
    void _put_value(uint8_t val) { }
    void _put_hex(uint32_t val) { }
    void _put_str(char *str) { }

    #define MEM32(addr)  (*(volatile uint32_t *)(addr))

#endif

/*
Functions Usage

To print while debugging, use the functions below, not printf().
On the PC they print. On the CPU they are empty, so they cost nothing there
and the same file still builds with generatehex.sh.

for a character: _put_byte('A');                        (putchar() on the PC)
for newline:     _put_byte('\n');
for string:      _put_str("your string here");
for number:      _put_value(your_number_here);           0 to 255, then a newline
for 32 bits:     _put_hex(your_32_bit_value_here);       8 hex digits, then a newline

Start every debug line with "dbg:" and end it with a newline (_put_value
and _put_hex end the line for you). test.sh and the evaluator skip the
lines that start with "dbg:", so these prints can stay in the file you
submit. Any other line you print counts as part of your output (see
"Output (PC)" at the top) and makes it wrong.

Examples:
        _put_str("dbg: start_point = ");     _put_value(start_point);
        _put_str("dbg: end_point = ");       _put_value(end_point);
        _put_str("dbg: ENCRYPTED_HI = ");    _put_hex(ENCRYPTED_HI);    // encrypted block, bytes 0..3
        _put_str("dbg: ENCRYPTED_LO = ");    _put_hex(ENCRYPTED_LO);    // encrypted block, bytes 4..7
        _put_str("dbg: first character = "); _put_byte(message[0]); _put_byte('\n');
        _put_str("dbg: Hello World!\n");

*/

// Custom Functions

// ############# Add your code here #############

__attribute__((always_inline)) static inline uint8_t get_sbox(uint8_t x) {
    if (x < 8) {
        return (0xDA09B65Cu >> (x << 2)) & 0xFu;
    } else {
        return (0x21748FE3u >> ((x - 8) << 2)) & 0xFu;
    }
}

__attribute__((always_inline)) static inline uint8_t get_inv_sbox(uint8_t x) {
    if (x < 8) {
        return (0xD21C8FE5u >> (x << 2)) & 0xFu;
    } else {
        return (0xA970364Bu >> ((x - 8) << 2)) & 0xFu;
    }
}

__attribute__((always_inline)) static inline void present_decrypt_32(
    uint32_t encrypted_hi, uint32_t encrypted_lo,
    uint32_t *dec_hi, uint32_t *dec_lo)
{
    uint16_t k2 = (uint16_t)(PRESENT_KEY_HI >> 16);
    uint32_t k1 = (PRESENT_KEY_HI << 16) | (PRESENT_KEY_MID >> 16);
    uint32_t k0 = (PRESENT_KEY_MID << 16) | PRESENT_KEY_LO;

    uint32_t state_hi = encrypted_hi;
    uint32_t state_lo = encrypted_lo;
    uint8_t round, i, p, shift, nib_lo, nib_hi, top;
    uint32_t new_k1, new_k0, in_hi, in_lo, out_hi, out_lo, bit, new_lo, new_hi;
    uint16_t new_k2, old_k2;
    uint32_t old_k1, old_k0;

    for (round = 1; round <= 31; ++round) {
        new_k2 = (k0 >> 3) & 0xFFFFu;
        new_k1 = ((k0 & 7u) << 29) | ((uint32_t)k2 << 13) | (k1 >> 19);
        new_k0 = (k1 << 13) | (k0 >> 19);

        k2 = new_k2; k1 = new_k1; k0 = new_k0;

        top = (uint8_t)(k2 >> 12);
        k2 = (k2 & 0x0FFFu) | (((uint16_t)get_sbox(top)) << 12);
        k0 ^= ((uint32_t)round << 15);
    }

    state_hi ^= (((uint32_t)k2 << 16) | (k1 >> 16));
    state_lo ^= ((k1 << 16) | (k0 >> 16));

    for (round = 31; round >= 1; --round) {
        in_hi = state_hi; in_lo = state_lo;
        out_hi = in_hi & 0x80000000u; out_lo = 0;
        p = 0;
        for (i = 0; i < 63; ++i) {
            bit = (p >= 32u) ? ((in_hi >> (p - 32u)) & 1u) : ((in_lo >> p) & 1u);
            if (bit) {
                if (i >= 32u) out_hi |= (1u << (i - 32u));
                else out_lo |= (1u << i);
            }
            p = (uint8_t)(p + 16u);
            if (p >= 63u) p = (uint8_t)(p - 63u);
        }
        state_hi = out_hi; state_lo = out_lo;

        new_lo = 0; new_hi = 0;
        for (i = 0; i < 8; ++i) {
            shift = (uint8_t)(i << 2);
            nib_lo = (uint8_t)((state_lo >> shift) & 0x0Fu);
            nib_hi = (uint8_t)((state_hi >> shift) & 0x0Fu);
            new_lo |= ((uint32_t)get_inv_sbox(nib_lo)) << shift;
            new_hi |= ((uint32_t)get_inv_sbox(nib_hi)) << shift;
        }
        state_lo = new_lo; state_hi = new_hi;

        k0 ^= ((uint32_t)round << 15);
        top = (uint8_t)(k2 >> 12);
        k2 = (k2 & 0x0FFFu) | (((uint16_t)get_inv_sbox(top)) << 12);

        old_k2 = (uint16_t)((k1 >> 13) & 0xFFFFu);
        old_k1 = ((k1 & 0x1FFFu) << 19) | (k0 >> 13);
        old_k0 = ((k0 & 0x1FFFu) << 19) | ((uint32_t)k2 << 3) | (k1 >> 29);

        k2 = old_k2; k1 = old_k1; k0 = old_k0;

        state_hi ^= (((uint32_t)k2 << 16) | (k1 >> 16));
        state_lo ^= ((k1 << 16) | (k0 >> 16));
    }

    *dec_hi = state_hi;
    *dec_lo = state_lo;
}

__attribute__((always_inline)) static inline uint8_t edge_weight(uint8_t a, uint8_t b)
{
    if (a > b) { uint8_t temp = a; a = b; b = temp; }
    if (a == 1u) {
        if (b == 4u || b == 6u) return 15u;
        if (b == 5u) return 5u;
        if (b == 36u) return 100u;
    }
    if (a == 2u && b == 4u) return 5u;
    if (a == 3u && b == 6u) return 5u;
    if (a == 4u && b == 14u) return 15u;
    if (a == 5u && (b == 7u || b == 8u)) return 11u;
    if (a == 7u) {
        if (b == 10u) return 5u;
        if (b == 15u) return 11u;
    }
    if (a == 8u) {
        if (b == 11u) return 5u;
        if (b == 20u) return 11u;
    }
    if (a == 9u) {
        if (b == 11u) return 7u;
        if (b == 12u) return 5u;
    }
    if (a == 11u && b == 19u) return 7u;
    if (a == 13u) {
        if (b == 14u) return 5u;
        if (b == 30u) return 19u;
    }
    if (a == 14u && b == 15u) return 5u;
    if (a == 16u) {
        if (b == 17u) return 5u;
        if (b == 23u) return 7u;
    }
    if (a == 18u && b == 19u) return 5u;
    if (a == 20u) {
        if (b == 21u) return 5u;
        if (b == 27u) return 11u;
    }
    if (a == 22u && b == 25u) return 5u;
    if (a == 23u) {
        if (b == 25u) return 7u;
        if (b == 26u) return 5u;
    }
    if (a == 24u && b == 27u) return 5u;
    if (a == 26u && b == 29u) return 11u;
    if (a == 27u && b == 29u) return 11u;
    if (a == 28u) {
        if (b == 31u) return 5u;
        if (b == 32u) return 15u;
    }
    if (a == 29u && b == 32u) return 5u;
    if (a == 30u) {
        if (b == 33u) return 5u;
        if (b == 35u) return 19u;
    }
    if (a == 31u) {
        if (b == 34u) return 5u;
        if (b == 35u) return 19u;
    }
    return 0;
}

__attribute__((always_inline)) static inline uint8_t dijkstra(
    uint8_t start, uint8_t destination, uint8_t *path)
{
    #ifdef __linux__
        static uint8_t linux_dist[37];
        volatile uint8_t *dist = linux_dist;
    #else
        volatile uint8_t *dist = (volatile uint8_t *) 0x02000020;
    #endif

    uint32_t v_lo = 0, v_hi = 0;
    uint8_t i, count, v, u, best, w, candidate, length, curr, prev, tmp;

    for (i = 1; i <= 36; ++i) {
        dist[i] = 250;
    }
    dist[start] = 0;

    for (count = 1; count <= 36; ++count) {
        u = 0;
        best = 250;

        for (i = 1; i <= 36; ++i) {
            uint32_t visited = (i <= 32) ? ((v_lo >> (i - 1)) & 1u) : ((v_hi >> (i - 33)) & 1u);
            if (!visited && dist[i] < best) {
                best = dist[i];
                u = i;
            }
        }
        if (u == 0 || u == destination) break;

        if (u <= 32) v_lo |= (1u << (u - 1));
        else        v_hi |= (1u << (u - 33));

        for (v = 1; v <= 36; ++v) {
            w = edge_weight(u, v);
            uint32_t v_visited = (v <= 32) ? ((v_lo >> (v - 1)) & 1u) : ((v_hi >> (v - 33)) & 1u);
            if (w != 0 && !v_visited) {
                candidate = dist[u] + w;
                if (candidate < dist[v]) {
                    dist[v] = candidate;
                }
            }
        }
    }

    if (dist[destination] == 250) return 0;

    length = 0;
    curr = destination;
    path[length++] = curr;

    while (curr != start && length < 37) {
        prev = 0;
        for (v = 1; v <= 36; ++v) {
            w = edge_weight(v, curr);
            if (w != 0 && dist[v] != 250) {
                if ((uint8_t)(dist[v] + w) == dist[curr]) {
                    prev = v;
                    break;
                }
            }
        }
        if (prev == 0) break;
        curr = prev;
        path[length++] = curr;
    }

    if (path[length - 1] != start) return 0;

    for (i = 0; i < (length >> 1); ++i) {
        tmp = path[i];
        path[i] = path[length - 1 - i];
        path[length - 1 - i] = tmp;
    }
    return length;
}

// ##############################################

// main function
int main(int argc, char const *argv[]) {

    #ifdef __linux__

        if (argc < 4) {
            _put_str("usage: ./Path_Planner_Dec <current_node> <next_node> <is_encrypted>\n");
            _put_str("       current_node     : where the bot is, e.g. 35 (the start box)\n");
            _put_str("       is_encrypted = 0 : next_node is a node number, e.g. 7\n");
            _put_str("       is_encrypted = 1 : next_node is the encrypted code, 16 hex digits\n");
            return 1;
        }
        uint8_t  CURRENT_NODE        = atoi(argv[1]);
        uint8_t  IS_ENCRYPTED        = atoi(argv[3]);
        uint8_t  NEXT_NODE           = 0;
        uint32_t ENCRYPTED_HI        = 0;
        uint32_t ENCRYPTED_LO        = 0;
        if (IS_ENCRYPTED) {
            if (!read_block(argv[2], &ENCRYPTED_HI, &ENCRYPTED_LO)) {
                _put_str("with is_encrypted = 1, next_node must be exactly 16 hex digits\n");
                return 1;
            }
        }
        else {
            NEXT_NODE = atoi(argv[2]);
        }
        uint8_t MESSAGE_0           = 0;
        uint8_t MESSAGE_1           = 0;
        uint8_t MESSAGE_2           = 0;
        uint8_t MESSAGE_3           = 0;
        uint8_t MESSAGE_4           = 0;
        uint8_t NODE_POINT          = 0;
        uint8_t CPU_DONE            = 0;

    #else
        // Address value of variables are updated for RISC-V Implementation
        // inputs: 0x02000000 .. 0x0200000F
        #define ENCRYPTED_HI        (* (volatile uint32_t * ) 0x02000000)
        #define ENCRYPTED_LO        (* (volatile uint32_t * ) 0x02000004)
        #define IS_ENCRYPTED        (* (volatile uint8_t  * ) 0x02000008)
        #define NEXT_NODE           (* (volatile uint8_t  * ) 0x0200000c)
        #define CURRENT_NODE        (* (volatile uint8_t  * ) 0x0200000d)
        // outputs: 0x02000010 .. 0x0200001F
        #define MESSAGE_0           (* (volatile uint8_t  * ) 0x02000010)
        #define MESSAGE_1           (* (volatile uint8_t  * ) 0x02000011)
        #define MESSAGE_2           (* (volatile uint8_t  * ) 0x02000012)
        #define MESSAGE_3           (* (volatile uint8_t  * ) 0x02000013)
        #define MESSAGE_4           (* (volatile uint8_t  * ) 0x02000014)
        #define NODE_POINT          (* (volatile uint8_t  * ) 0x02000018)
        #define CPU_DONE            (* (volatile uint8_t  * ) 0x0200001c)

    #endif

    // read once here: for the next run, the program may write IS_ENCRYPTED = 0
    uint8_t is_encrypted = IS_ENCRYPTED;

    // the message: bytes 1..5 of the decrypted block (0x00 = no character)
    uint8_t message[5] = { 0, 0, 0, 0, 0 };

    // array to store the planned path
    uint8_t path_planned[40];
    // index to keep track of the path_planned array
    uint8_t idx = 0;

    uint8_t start_point = CURRENT_NODE;   // where the bot is
    uint8_t end_point   = 0;              // where the bot goes

    // ############# Add your code here #############

    if (!is_encrypted) {
        // Normal path-planning mode
        end_point = NEXT_NODE;
    }
    else {
        // Encrypted mode: decrypt 64-bit PRESENT block
        uint32_t dec_hi, dec_lo;
        present_decrypt_32(ENCRYPTED_HI, ENCRYPTED_LO, &dec_hi, &dec_lo);

        // Extract message (bytes 1..5)
        message[0] = (uint8_t)(dec_hi >> 16);
        message[1] = (uint8_t)(dec_hi >> 8);
        message[2] = (uint8_t)(dec_hi);
        message[3] = (uint8_t)(dec_lo >> 24);
        message[4] = (uint8_t)(dec_lo >> 16);

        // Byte 7 contains the drop node
        end_point = (uint8_t)(dec_lo);

        // Prepare next run when done flag == 0
        uint8_t done_flag = (uint8_t)(dec_hi >> 24);
        uint8_t next_pickup = (uint8_t)(dec_lo >> 8);

        if (done_flag == 0 &&
            next_pickup >= 1 && next_pickup <= 36 &&
            end_point >= 1 && end_point <= 36) {

            CURRENT_NODE = end_point;
            NEXT_NODE = next_pickup;
            IS_ENCRYPTED = 0;
        }
    }

    // Single dijkstra execution directly using main()'s path_planned array
    if (start_point >= 1 && start_point <= 36 &&
        end_point >= 1 && end_point <= 36) {
        idx = dijkstra(start_point, end_point, path_planned);
    }

    // ##############################################

    // the message bytes are written into data memory (encrypted block only).
    if (is_encrypted) {
        MESSAGE_0 = message[0];
        MESSAGE_1 = message[1];
        MESSAGE_2 = message[2];
        MESSAGE_3 = message[3];
        MESSAGE_4 = message[4];
    }
    // the node values are written into data memory sequentially.
    for (int i = 0; i < idx; ++i) {
        NODE_POINT = path_planned[i];
    }
    // Path Planning Computation Done Flag
    CPU_DONE = 1;

    #ifdef __linux__    // for host pc: the output test.sh reads (see "Output (PC)" at the top)

        if (is_encrypted) {
            _put_str("Message : ");
            for (int i = 0; i < 5; ++i) {
                if (message[i]) _put_byte(message[i]);
            }
            _put_byte('\n');
        }
        for (int i = 0; i < idx; ++i) {
            _put_value(path_planned[i]);
        }
        if (is_encrypted) {
            if (IS_ENCRYPTED == 0) {            // the inputs written for the next run
                _put_str("Next current_node : ");
                _put_value(CURRENT_NODE);
                _put_str("Next next_node : ");
                _put_value(NEXT_NODE);
            }
            else {
                _put_str("Done\n");
            }
        }

    #endif

    return 0;
}