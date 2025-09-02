public class CardTransactionsResponse {
    public List<CardWallet> cardWalletTransactions;
    
    public class CardWallet {
        public Wallet            wallet;
        public WalletType        walletType;
        public List<Transaction1> recentTransactions;
    }
    public class Wallet {
        public String  walletName;
        public Decimal balance;
        public String  activeEndTs;
        public FundingDescription fundingDescription;
    }
    public class FundingDescription {
        public Decimal fundAmount;
        public String  fundDate;
    }
    public class WalletType {
        public String walletTypeName;
        public String configJson;
    }
    public class Transaction1 {
        public String  transactionCode;
        public String  transactionType;
        public String  transactionDate;
        public Decimal transactionAmount;
        public String  notes;
        public String  transactionDetailType;
        public Boolean isPending;
    }
}