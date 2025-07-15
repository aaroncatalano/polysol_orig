import React, { useState } from 'react';
import { X, AlertCircle, Loader2 } from 'lucide-react';

interface BetConfirmationModalProps {
  isOpen: boolean;
  onClose: () => void;
  onConfirm: () => Promise<void>;
  betDetails: {
    outcome: string;
    amount: number;
    estimatedShares: number;
    tradingFee: number;
  };
}

const BetConfirmationModal: React.FC<BetConfirmationModalProps> = ({
  isOpen,
  onClose,
  onConfirm,
  betDetails
}) => {
  const [isProcessing, setIsProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  if (!isOpen) return null;

  const totalCost = betDetails.amount + betDetails.tradingFee;

  const handleConfirm = async () => {
    try {
      setIsProcessing(true);
      setError(null);
      await onConfirm();
      onClose();
    } catch (err: any) {
      setError(err.message || 'Failed to place bet');
    } finally {
      setIsProcessing(false);
    }
  };

  return (
    <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50 p-4">
      <div className="bg-[#1A1B1E] rounded-xl p-6 max-w-md w-full mx-auto">
        <div className="flex justify-between items-center mb-6">
          <h3 className="text-xl font-bold">Confirm Your Bet</h3>
          <button
            onClick={onClose}
            className="text-gray-400 hover:text-white transition-colors"
            disabled={isProcessing}
          >
            <X className="h-6 w-6" />
          </button>
        </div>

        <div className="space-y-4 mb-6">
          <div className="flex justify-between">
            <span className="text-gray-400">Outcome</span>
            <span className="font-medium">{betDetails.outcome}</span>
          </div>
          <div className="flex justify-between">
            <span className="text-gray-400">Amount</span>
            <span className="font-medium">{betDetails.amount} USDC</span>
          </div>
          <div className="flex justify-between">
            <span className="text-gray-400">Estimated Shares</span>
            <span className="font-medium">{betDetails.estimatedShares.toFixed(2)}</span>
          </div>
          <div className="flex justify-between">
            <span className="text-gray-400">Trading Fee (4%)</span>
            <span className="font-medium">{betDetails.tradingFee.toFixed(2)} USDC</span>
          </div>
          <div className="border-t border-gray-800 pt-4">
            <div className="flex justify-between">
              <span className="text-gray-400">Total Cost</span>
              <span className="font-bold text-lg">
                {totalCost.toFixed(2)} USDC
              </span>
            </div>
          </div>
        </div>

        {error && (
          <div className="bg-red-500/10 text-red-500 p-4 rounded-lg mb-4 flex items-center">
            <AlertCircle className="h-5 w-5 mr-2 flex-shrink-0" />
            <p className="text-sm">{error}</p>
          </div>
        )}

        <div className="bg-blue-500/10 text-blue-400 p-4 rounded-lg mb-6 flex items-start space-x-3">
          <AlertCircle className="h-5 w-5 mt-0.5 flex-shrink-0" />
          <div className="text-sm">
            <p className="font-medium mb-1">Important Information</p>
            <ul className="list-disc list-inside space-y-1">
              <li>This transaction will require a wallet signature</li>
              <li>Funds will be withdrawn immediately upon confirmation</li>
              <li>Each share will be worth 1 USDC if the outcome is correct</li>
              <li>Trading fees are non-refundable</li>
            </ul>
          </div>
        </div>

        <div className="flex flex-col sm:flex-row space-y-3 sm:space-y-0 sm:space-x-4">
          <button
            onClick={onClose}
            className="flex-1 px-4 py-2 rounded-lg border border-gray-600 text-gray-400 hover:bg-gray-800 transition-colors"
            disabled={isProcessing}
          >
            Cancel
          </button>
          <button
            onClick={handleConfirm}
            disabled={isProcessing}
            className="flex-1 px-4 py-2 rounded-lg bg-blue-600 text-white hover:bg-blue-700 transition-colors flex items-center justify-center"
          >
            {isProcessing ? (
              <>
                <Loader2 className="h-5 w-5 mr-2 animate-spin" />
                Processing...
              </>
            ) : (
              'Confirm Bet'
            )}
          </button>
        </div>
      </div>
    </div>
  );
};

export default BetConfirmationModal;