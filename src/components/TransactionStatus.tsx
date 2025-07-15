import React from 'react';
import { CheckCircle, XCircle, Loader2 } from 'lucide-react';

interface TransactionStatusProps {
  isOpen: boolean;
  status: 'processing' | 'success' | 'error';
  message: string;
  onClose: () => void;
}

const TransactionStatus: React.FC<TransactionStatusProps> = ({
  isOpen,
  status,
  message,
  onClose
}) => {
  if (!isOpen) return null;

  return (
    <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center z-50 p-4">
      <div className="bg-[#1A1B1E] rounded-xl p-6 max-w-md w-full mx-auto">
        <div className="flex flex-col items-center text-center">
          {status === 'processing' && (
            <Loader2 className="h-12 w-12 text-blue-500 animate-spin mb-4" />
          )}
          {status === 'success' && (
            <CheckCircle className="h-12 w-12 text-green-500 mb-4" />
          )}
          {status === 'error' && (
            <XCircle className="h-12 w-12 text-red-500 mb-4" />
          )}

          <h3 className="text-xl font-bold mb-2">
            {status === 'processing' && 'Processing Transaction'}
            {status === 'success' && 'Transaction Successful'}
            {status === 'error' && 'Transaction Failed'}
          </h3>

          <p className="text-gray-400 mb-6">{message}</p>

          <button
            onClick={onClose}
            className="px-6 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 transition-colors"
          >
            {status === 'processing' ? 'Please Wait...' : 'Close'}
          </button>
        </div>
      </div>
    </div>
  );
};

export default TransactionStatus;