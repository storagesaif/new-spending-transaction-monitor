#!/usr/bin/env python3
"""Check user ID for Jessica Perez"""
import asyncio
from sqlalchemy import select
from db.database import SessionLocal
from db.models import User, Transaction

async def check_user():
    async with SessionLocal() as session:
        # Find Jessica Perez
        result = await session.execute(
            select(User.id, User.email, User.keycloak_id)
            .where(User.email == 'jessica.perez@example.com')
        )
        user = result.first()
        
        if user:
            print(f'✅ Found user: {user.email}')
            print(f'   Database ID: {user.id}')
            print(f'   Keycloak ID: {user.keycloak_id}')
            
            # Count transactions
            tx_result = await session.execute(
                select(Transaction)
                .where(Transaction.user_id == user.id)
                .limit(5)
            )
            transactions = tx_result.scalars().all()
            print(f'   Transactions: {len(transactions)} (showing first 5)')
            for tx in transactions:
                print(f'     • {tx.merchant_name}: ${tx.amount} on {tx.transaction_date}')
        else:
            print('❌ User not found')

if __name__ == '__main__':
    asyncio.run(check_user())
