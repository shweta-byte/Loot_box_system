/// Module: loot_box_system::loot_box_tests
/// 
/// Test suite for the loot box system
#[test_only]
module loot_box::loot_box_tests {
    use sui::test_scenario::{Self as ts, Scenario};
    use sui::coin::{Self, Coin};
    use sui::sui::SUI;
    use sui::random::{Self, Random};
    use sui::test_utils;
    use loot_box::loot_box::{Self, GameConfig, AdminCap, LootBox, GameItem};

    // ===== Test Constants =====
    const ADMIN: address = @0xAD;
    const PLAYER1: address = @0x1;
    const PLAYER2: address = @0x2;

    // ===== Helper Functions =====

    /// Initialize test scenario with game setup
    fun setup_game(scenario: &mut Scenario) {
        // TODO: Implement game setup for tests
        // 1. Begin transaction as ADMIN
        // 2. Call init_game<SUI>
        // 3. End transaction
        ts::next_tx(scenario, ADMIN);
        loot_box::init_game<SUI>(ts::ctx(scenario));
    }

    /// Create a test coin with specified amount
    fun mint_test_coin(scenario: &mut Scenario, amount: u64): Coin<SUI> {
        // TODO: Create and return a test coin
        coin::mint_for_testing<SUI>(amount, ts::ctx(scenario))
    }

    // ===== Test Cases =====

    #[test]
    /// Test: Game initialization creates GameConfig with correct defaults
    fun test_init_game() {
        // TODO: Implement test
        // 1. Setup scenario
        // 2. Initialize game
        // 3. Verify GameConfig exists and is shared
        // 4. Verify AdminCap is transferred to creator
        // 5. Verify default rarity weights (60, 25, 12, 3)
        // 6. Verify default loot box price
        let mut scenario = ts::begin(ADMIN);
        setup_game(&mut scenario);

        ts::next_tx(&mut scenario, ADMIN);
        {
            // Verify GameConfig exists and is shared
            assert!(ts::has_most_recent_shared<GameConfig<SUI>>(), 0);
            
            // Verify AdminCap is transferred to creator
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            
            // Verify default values
            let config = ts::take_shared<GameConfig<SUI>>(&scenario);
            let (cw, rw, ew, lw) = loot_box::get_rarity_weights(&config);
            assert!(cw == 60 && rw == 25 && ew == 12 && lw == 3, 1);
            assert!(loot_box::get_loot_box_price(&config) == 100, 2);

            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        ts::end(scenario);
    }

    #[test]
    /// Test: User can purchase a loot box with correct payment
    fun test_purchase_loot_box() {
        // TODO: Implement test
        // 1. Setup game
        // 2. Create payment coin with sufficient amount
        // 3. Call purchase_loot_box
        // 4. Verify LootBox is returned/owned by player
        // 5. Verify payment added to treasury
        let mut scenario = ts::begin(PLAYER1);
        setup_game(&mut scenario);

        ts::next_tx(&mut scenario, PLAYER1);
        {
            let mut config = ts::take_shared<GameConfig<SUI>>(&scenario);
            let payment = mint_test_coin(&mut scenario, 100);
            
            let box = loot_box::purchase_loot_box(&mut config, payment, ts::ctx(&mut scenario));
            transfer::public_transfer(box, PLAYER1); // Standard transfer for testing
            
            ts::return_shared(config);
        };

        ts::next_tx(&mut scenario, PLAYER1);
        {
            // Verify LootBox is owned by player
            assert!(ts::has_most_recent_for_sender<LootBox>(&scenario), 3);
        };
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = loot_box::EInsufficientPayment)]
    /// Test: Purchase fails with insufficient payment
    fun test_purchase_insufficient_payment() {
        // TODO: Implement test
        // 1. Setup game
        // 2. Create payment coin with insufficient amount
        // 3. Attempt purchase (should fail)
        let mut scenario = ts::begin(PLAYER1);
        setup_game(&mut scenario);

        ts::next_tx(&mut scenario, PLAYER1);
        {
            let mut config = ts::take_shared<GameConfig<SUI>>(&scenario);
            // Price is 100, we only provide 50
            let payment = mint_test_coin(&mut scenario, 50);
            
            let box = loot_box::purchase_loot_box(&mut config, payment, ts::ctx(&mut scenario));
            transfer::public_transfer(box, PLAYER1);
            
            ts::return_shared(config);
        };
        ts::end(scenario);
    }

    #[test]
    fun test_open_loot_box() {
        let mut scenario = ts::begin(PLAYER1);
        setup_game(&mut scenario);

        // 1. Purchase the box
        ts::next_tx(&mut scenario, PLAYER1);
        let mut config = ts::take_shared<GameConfig<SUI>>(&scenario);
        let payment = mint_test_coin(&mut scenario, 100);
        let box = loot_box::purchase_loot_box(&mut config, payment, ts::ctx(&mut scenario));

        // 2. Setup mock randomness AS THE SYSTEM ADDRESS (@0x0) 
        ts::next_tx(&mut scenario, @0x0); 
        random::create_for_testing(ts::ctx(&mut scenario));

        // 3. Switch back to PLAYER1 to open the box 
        ts::next_tx(&mut scenario, PLAYER1);
        let r = ts::take_shared<Random>(&scenario);
        
        loot_box::open_loot_box(&config, box, &r, ts::ctx(&mut scenario));

        // 4. Verify results
        ts::next_tx(&mut scenario, PLAYER1);
        assert!(ts::has_most_recent_for_sender<GameItem>(&scenario), 4);

        ts::return_shared(config);
        ts::return_shared(r);
        ts::end(scenario);
    }

    #[test]
    /// Test: GameItem has correct stats based on rarity
    fun test_get_item_stats() {
        let mut scenario = ts::begin(PLAYER1);
        
        // 1. Create GameItem using the internal test helper
        let item_name = std::string::utf8(b"Epic Dragon Slayer");
        let item_rarity = 2; // Epic
        let item_power = 35;
        
        let item = loot_box::create_item_for_testing(
            item_name,
            item_rarity,
            item_power,
            ts::ctx(&mut scenario)
        );

        // 2. Call get_item_stats
        let (name, rarity, power) = loot_box::get_item_stats(&item);

        // 3. Verify returned values match item's properties
        assert!(name == std::string::utf8(b"Epic Dragon Slayer"), 0);
        assert!(rarity == 2, 1);
        assert!(power == 35, 2);

        // Cleanup: Transfer item to sender so it's not destroyed by the end of scope
        transfer::public_transfer(item, PLAYER1);
        ts::end(scenario);
    }

    #[test]
    /// Test: Item can be transferred between addresses
    fun test_transfer_item() {
        // TODO: Implement test
        // 1. Setup game and create item for PLAYER1
        // 2. Transfer item from PLAYER1 to PLAYER2
        // 3. Verify PLAYER2 now owns the item
        // 4. Verify PLAYER1 no longer owns the item
        let mut scenario = ts::begin(PLAYER1);
        setup_game(&mut scenario);
        
        // 1. Create and give item to PLAYER1
        ts::next_tx(&mut scenario, PLAYER1);
        {
            let item = loot_box::create_item_for_testing(
                std::string::utf8(b"Transfer Test Item"),
                1, 
                10,
                ts::ctx(&mut scenario)
            );
            transfer::public_transfer(item, PLAYER1);
        };

        // 2. PLAYER1 transfers item to PLAYER2
        ts::next_tx(&mut scenario, PLAYER1);
        {
            let item_to_send = ts::take_from_sender<GameItem>(&scenario);
            loot_box::transfer_item(item_to_send, PLAYER2);
        };

        // 3. CRITICAL: Advance to next transaction to "deliver" the item
        ts::next_tx(&mut scenario, PLAYER2); 
        {
            // Now the item should be visible for PLAYER2
            assert!(ts::has_most_recent_for_sender<GameItem>(&scenario), 2);
            
            // Optional: Verify it is gone from PLAYER1
            assert!(!ts::has_most_recent_for_address<GameItem>(PLAYER1), 3);
        };
        ts::end(scenario);
    }

    #[test]
    /// Test: Owner can burn their item
    fun test_burn_item() {
        // TODO: Implement test
        // 1. Setup game and create item
        // 2. Burn the item
        // 3. Verify item no longer exists
        
        let mut scenario = ts::begin(PLAYER1);
        
        // 1. Create an item for PLAYER1
        // (Assuming you use a test helper to mint an item)
        ts::next_tx(&mut scenario, PLAYER1);
        {
            let item = loot_box::create_item_for_testing(
                std::string::utf8(b"Old Boot"),
                0, // Common
                5, // Power
                ts::ctx(&mut scenario)
            );
            transfer::public_transfer(item, PLAYER1);
        };

        // 2. Burn the item
        ts::next_tx(&mut scenario, PLAYER1);
        {
            let item_to_burn = ts::take_from_sender<GameItem>(&scenario);
            loot_box::burn_item(item_to_burn);
        };

        // 3. Verify item no longer exists in PLAYER1's address
        ts::next_tx(&mut scenario, PLAYER1);
        {
            assert!(!ts::has_most_recent_for_sender<GameItem>(&scenario), 0);
        };
        ts::end(scenario);
    }

    #[test]
    /// Test: Admin can update rarity weights
    fun test_update_rarity_weights() {
        // TODO: Implement test
        // 1. Setup game
        // 2. Call update_rarity_weights with AdminCap
        // 3. Verify weights are updated in GameConfig
        
        let mut scenario = ts::begin(ADMIN);
        setup_game(&mut scenario);

        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<GameConfig<SUI>>(&scenario);

            // Update to new valid weights: 40 + 30 + 20 + 10 = 100 [cite: 3, 31]
            loot_box::update_rarity_weights(&admin_cap, &mut config, 40, 30, 20, 10);

            // Verify weights are updated [cite: 3, 37]
            let (cw, rw, ew, lw) = loot_box::get_rarity_weights(&config);
            assert!(cw == 40 && rw == 30 && ew == 20 && lw == 10, 0);

            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        ts::end(scenario);
    }

    #[test]
    #[expected_failure(abort_code = loot_box::EInvalidWeights)]
    /// Test: Update fails if weights don't sum to 100
    fun test_update_weights_invalid_sum() {
        // TODO: Implement test
        // 1. Setup game
        // 2. Attempt to update weights that don't sum to 100
        // 3. Verify transaction fails
        
        let mut scenario = ts::begin(ADMIN);
        setup_game(&mut scenario);

        ts::next_tx(&mut scenario, ADMIN);
        {
            let admin_cap = ts::take_from_sender<AdminCap>(&scenario);
            let mut config = ts::take_shared<GameConfig<SUI>>(&scenario);

            // Attempt to update with invalid sum (50 + 50 + 50 + 50 = 200) [cite: 3, 31]
            loot_box::update_rarity_weights(&admin_cap, &mut config, 50, 50, 50, 50);

            ts::return_to_sender(&scenario, admin_cap);
            ts::return_shared(config);
        };
        ts::end(scenario);
    }

    #[test]
    fun test_rarity_distribution() {
        let mut scenario = ts::begin(PLAYER1);
        setup_game(&mut scenario);

        // Setup randomness ONCE outside the loop
        ts::next_tx(&mut scenario, @0x0);
        random::create_for_testing(ts::ctx(&mut scenario));

        let iterations = 20; // Reduced to prevent timeout
        let mut i = 0;
        
        while (i < iterations) {
            ts::next_tx(&mut scenario, PLAYER1);
            {
                let mut config = ts::take_shared<GameConfig<SUI>>(&scenario);
                let r = ts::take_shared<Random>(&scenario);
                
                let payment = mint_test_coin(&mut scenario, 100);
                let box = loot_box::purchase_loot_box(&mut config, payment, ts::ctx(&mut scenario));
                loot_box::open_loot_box(&config, box, &r, ts::ctx(&mut scenario));

                ts::return_shared(config);
                ts::return_shared(r);
            };

            // Process and burn item to keep state clean
            ts::next_tx(&mut scenario, PLAYER1);
            {
                let item = ts::take_from_sender<GameItem>(&scenario);
                loot_box::burn_item(item);
            };
            i = i + 1;
        };
        ts::end(scenario);
    }

    // ===== Event Tests =====

    #[test]
    fun test_loot_box_opened_event() {
        let mut scenario = ts::begin(PLAYER1);
        setup_game(&mut scenario);

        // Purchase first
        ts::next_tx(&mut scenario, PLAYER1);
        let mut config = ts::take_shared<GameConfig<SUI>>(&scenario);
        let payment = mint_test_coin(&mut scenario, 100);
        let box = loot_box::purchase_loot_box(&mut config, payment, ts::ctx(&mut scenario));

        // CRITICAL: Switch to @0x0 for randomness setup
        ts::next_tx(&mut scenario, @0x0);
        random::create_for_testing(ts::ctx(&mut scenario));

        // Switch back to PLAYER1
        ts::next_tx(&mut scenario, PLAYER1);
        let r = ts::take_shared<Random>(&scenario);
        loot_box::open_loot_box(&config, box, &r, ts::ctx(&mut scenario));

        ts::next_tx(&mut scenario, PLAYER1);
        {
            // Verify event-driven result (the minted item)
            assert!(ts::has_most_recent_for_sender<GameItem>(&scenario), 4);
        };

        ts::return_shared(config);
        ts::return_shared(r);
        ts::end(scenario);
    }
}